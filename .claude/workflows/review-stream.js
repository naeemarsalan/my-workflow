export const meta = {
  name: 'review-stream',
  description: 'Review one stream branch before it is merged: find problems by dimension, then try to refute each',
  whenToUse: 'Before the integrator merges ws/<stream>. Read-only. args: {repo: "/abs/path", stream: "api", base?: "main"}',
  phases: [
    { title: 'Find', detail: 'one reviewer per dimension over the branch diff' },
    { title: 'Verify', detail: 'one sceptic per finding, told to refute it' },
  ],
}

const repo = args && args.repo, stream = args && args.stream, base = (args && args.base) || 'main'
if (!repo || !stream) throw new Error('args.repo and args.stream are required')
const diff = `git -C ${repo} diff ${base}...ws/${stream}`

const FINDINGS = {
  type: 'object',
  required: ['findings'],
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        required: ['title', 'file', 'why'],
        properties: {
          title: { type: 'string' }, file: { type: 'string' }, line: { type: 'integer' },
          why: { type: 'string', description: 'what goes wrong, concretely' },
          severity: { type: 'string', enum: ['blocks-merge', 'should-fix', 'note'] },
        },
      },
    },
  },
}
const VERDICT = {
  type: 'object',
  required: ['real', 'evidence'],
  properties: { real: { type: 'boolean' }, evidence: { type: 'string' } },
}

const DIMENSIONS = [
  { key: 'lane', prompt: `Does the branch stay in its lane? Compare the files it changes with the directories .agents/briefs/${stream}.md gives it (plus status/${stream}.md, proposals/ and the top of other streams' inbox files). Report each file outside the lane, and any edit to AGENTS.md or CONTRACT.md.` },
  { key: 'contract', prompt: `Does the branch keep CONTRACT.md? Check every name, port, schema and interface it touches against the contract, and each line under "Behaviours every stream must keep". Report each place it differs.` },
  { key: 'correctness', prompt: `Find correctness bugs in the changed code: wrong logic, unhandled failure, a script that cannot run as written, a check that always passes. Run the stream's quick check if the brief names one and it is safe and read-only.` },
  { key: 'claims', prompt: `Compare status/${stream}.md on the branch with what the branch contains. Report each thing the status calls proven or done that the diff or the repository does not support, and each "done" line of the brief that the status claims without a check that could show it.` },
  { key: 'sensitive', prompt: `Look for anything that must not be in the repository: passwords, keys, tokens, real people's names, real host names or addresses, in the diff and in commit messages (git -C ${repo} log ${base}..ws/${stream}). Report the file and line; never copy the value itself into your answer.` },
]

const results = await pipeline(
  DIMENSIONS,
  d => agent(`You are reviewing branch ws/${stream} of ${repo} before it is merged into ${base}. See the change with: ${diff} (add --stat first). ` +
             `Read .agents/briefs/${stream}.md, AGENTS.md and CONTRACT.md from ${base}. ${d.prompt} Read only: change nothing, check nothing out. ` +
             `Report only what you can point at; an empty list is a fine answer.`,
             { label: `find:${d.key}`, phase: 'Find', schema: FINDINGS }),
  (r, d) => parallel(((r && r.findings) || []).map(f => () =>
    agent(`A reviewer of branch ws/${stream} of ${repo} (dimension: ${d.key}) claims: "${f.title}" in ${f.file}${f.line ? ':' + f.line : ''}. ` +
          `Their reason: ${f.why}\nTry to refute it: read the file on the branch (git -C ${repo} show ws/${stream}:${f.file}), the brief and the contract. ` +
          `real=false if the claim is wrong, already handled elsewhere, or allowed by the brief; real=true only with evidence you can quote. Read only.`,
          { label: `verify:${d.key}:${f.file}`, phase: 'Verify', schema: VERDICT })
      .then(v => ({ ...f, dimension: d.key, verdict: v })))),
)

const all = results.flat().filter(Boolean)
const confirmed = all.filter(f => f.verdict && f.verdict.real)
const unverified = all.filter(f => !f.verdict)
if (unverified.length) log(`${unverified.length} finding(s) could not be verified and are listed separately`)
const blocks = confirmed.filter(f => f.severity === 'blocks-merge')
return {
  stream,
  verdict: blocks.length ? 'do not merge' : confirmed.length ? 'merge after fixes, or merge and write them to its inbox' : 'merge',
  confirmed: confirmed.map(f => ({ dimension: f.dimension, severity: f.severity || 'should-fix', title: f.title, file: f.file, line: f.line, why: f.why, evidence: f.verdict.evidence })),
  refuted: all.filter(f => f.verdict && !f.verdict.real).length,
  unverified: unverified.map(f => ({ dimension: f.dimension, title: f.title, file: f.file })),
}
