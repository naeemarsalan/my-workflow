export const meta = {
  name: 'plan-to-streams',
  description: 'Turn docs/01-plan.md into a stream split, one brief per stream and a contract draft',
  whenToUse: 'After the plan is written and before scripts/launch.sh. args: {repo: "/abs/path", maxStreams?: 6}',
  phases: [
    { title: 'Split', detail: 'two independent stream splits, then a judge picks and merges' },
    { title: 'Brief', detail: 'one writer per stream, then one reviewer per brief' },
    { title: 'Contract', detail: 'interfaces between the streams, then a completeness critic' },
  ],
}

const repo = args && args.repo
if (!repo) throw new Error('args.repo is required: the absolute path of the repository')
const MAX = (args && args.maxStreams) || 6

const SPLIT = {
  type: 'object',
  required: ['streams'],
  properties: {
    streams: {
      type: 'array',
      items: {
        type: 'object',
        required: ['name', 'goal', 'owns', 'done'],
        properties: {
          name: { type: 'string', description: 'lower-case letters, digits, hyphens' },
          goal: { type: 'string' },
          owns: { type: 'array', items: { type: 'string' }, description: 'directories only this stream writes' },
          needs: { type: 'array', items: { type: 'string' }, description: 'names of streams it depends on' },
          credentials: { type: 'boolean' },
          done: { type: 'array', items: { type: 'string' }, description: 'checkable statements' },
        },
      },
    },
    reason: { type: 'string' },
  },
}
const REVIEW = {
  type: 'object',
  required: ['ok', 'problems'],
  properties: { ok: { type: 'boolean' }, problems: { type: 'array', items: { type: 'string' } }, fixed: { type: 'boolean' } },
}
const CRITIC = {
  type: 'object',
  required: ['gaps'],
  properties: { gaps: { type: 'array', items: { type: 'string' } } },
}

const RULES = `Rules for a good split: split by what can be built and proven independently, not by layer; at most ${MAX} streams, ` +
  `always including "integrator" (merges the others, owns CONTRACT.md) and, if anything is pushed or deployed, one "publisher" ` +
  `(the only stream with credentials unless the plan says otherwise); no two streams own the same directory; a stream that would ` +
  `wait on another for most of its work is merged into it; every "done" line must be checkable by running something.`

phase('Split')
const angles = [
  'Start from the plan\'s "Done means" list: which statements can be proven without the others?',
  'Start from the risks and the out-of-bounds list: which work is dangerous and should sit alone with its own credentials?',
]
const splits = (await parallel(angles.map((a, i) => () =>
  agent(`Read ${repo}/docs/01-plan.md, ${repo}/AGENTS.md and ${repo}/CONTRACT.md. Propose how to split the work into streams. ` +
        `${a} ${RULES} Read only; write nothing.`, { label: `split:${i + 1}`, phase: 'Split', schema: SPLIT })))).filter(Boolean)
if (!splits.length) throw new Error('no split was produced: is docs/01-plan.md filled in?')
const chosen = await agent(
  `Two proposals for splitting the work of ${repo}/docs/01-plan.md into streams follow. Produce the final split: take the better one ` +
  `as the base and graft what the other does better. ${RULES} Say in "reason" what you took from each.\n\n` +
  splits.map((s, i) => `PROPOSAL ${i + 1}:\n${JSON.stringify(s, null, 1)}`).join('\n\n'),
  { label: 'split:judge', phase: 'Split', schema: SPLIT })
let streams = (chosen || splits[0]).streams
if (streams.length > MAX) { log(`split had ${streams.length} streams; keeping the first ${MAX}, dropped: ${streams.slice(MAX).map(s => s.name).join(', ')}`); streams = streams.slice(0, MAX) }
log(`streams: ${streams.map(s => s.name).join(', ')}`)

const briefs = await pipeline(
  streams,
  s => agent(
    `In the repository ${repo}: run scripts/new-stream.sh ${s.name} if .agents/briefs/${s.name}.md does not exist, then fill in ` +
    `.agents/briefs/${s.name}.md following the headings of .agents/briefs/_template.md exactly. One page. This stream:\n` +
    `${JSON.stringify(s, null, 1)}\nAll streams: ${streams.map(x => `${x.name} (${x.goal})`).join('; ')}.\n` +
    `Take goals, limits and out-of-bounds from docs/01-plan.md. Write only that brief file (and what new-stream.sh creates). ` +
    `Do not commit. Return the path you wrote.`, { label: `brief:${s.name}`, phase: 'Brief' }),
  (path, s) => agent(
    `Review the brief ${repo}/.agents/briefs/${s.name}.md against ${repo}/docs/01-plan.md and ${repo}/AGENTS.md. Problems to look for: ` +
    `a "done" line nothing could check; a directory another stream also owns (the others: ${streams.filter(x => x.name !== s.name).map(x => `${x.name} owns ${(x.owns || []).join(',')}`).join('; ')}); ` +
    `credentials the plan does not give it; more than one page; anything from the plan's out-of-bounds list not carried over. ` +
    `Fix what you find in that one file, set fixed=true if you changed it, and list what you found. Do not commit.`,
    { label: `review:${s.name}`, phase: 'Brief', schema: REVIEW }).then(r => ({ stream: s.name, review: r })),
)

phase('Contract')
const contract = await agent(
  `In ${repo}: the streams are ${streams.map(s => s.name).join(', ')}; their briefs are in .agents/briefs/. Fill in CONTRACT.md: ` +
  `the "Repository layout and owners" table from the briefs' directories, "Interfaces between streams" from every "Depends on / provides" ` +
  `line (provider, users, exact shape, how to check), and "Behaviours every stream must keep" from the plan's out-of-bounds list. ` +
  `Keep the headings. Also write the line STREAMS="..." (integrator last) into workflow.env.example in place of the example line. ` +
  `Do not commit. Return a short list of what you wrote and any interface two briefs describe differently.`,
  { label: 'contract', phase: 'Contract' })
const critic = await agent(
  `Completeness check of the fan-out for ${repo}. Read docs/01-plan.md, CONTRACT.md and every file in .agents/briefs/ except _template.md. ` +
  `List gaps only: a "Done means" line of the plan that no brief's definition of done covers; a directory nobody owns or two own; ` +
  `a need one brief states that no other brief provides; an out-of-bounds rule missing from AGENTS.md or CONTRACT.md. ` +
  `Read only. An empty list is a fine answer.`, { label: 'critic', phase: 'Contract', schema: CRITIC })

return {
  streams: streams.map(s => ({ name: s.name, goal: s.goal, credentials: !!s.credentials })),
  why: chosen && chosen.reason,
  briefReviews: briefs.filter(Boolean),
  contract,
  gaps: critic ? critic.gaps : ['the completeness check did not run'],
  next: 'Read the briefs and CONTRACT.md, fix the gaps, commit, then scripts/launch.sh',
}
