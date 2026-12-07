export const meta = {
  name: 'tick',
  description: 'One orchestrator look: which streams need attention, and what is actually true for each',
  whenToUse: 'On a timer or when asked "where are we". Read-only. args: {repo: "/abs/path"}',
  phases: [
    { title: 'Overview', detail: 'scripts/overview.sh and the open questions' },
    { title: 'Look', detail: 'one reader per stream that needs attention' },
    { title: 'Report', detail: 'what changed, what waits on the owner, what to do' },
  ],
}

const repo = args && args.repo
if (!repo) throw new Error('args.repo is required: the absolute path of the repository')

const OVERVIEW = {
  type: 'object',
  required: ['streams'],
  properties: {
    warnings: { type: 'array', items: { type: 'string' }, description: 'lines of overview.sh that start with !!' },
    streams: {
      type: 'array',
      items: {
        type: 'object',
        required: ['name', 'runner', 'status', 'needsLook'],
        properties: {
          name: { type: 'string' },
          runner: { type: 'string', enum: ['running', 'parked', 'STOPPED'] },
          status: { type: 'string', description: 'first line of its status file' },
          ageMinutes: { type: 'integer' },
          openInbox: { type: 'integer' },
          needsLook: { type: 'boolean' },
          why: { type: 'string' },
        },
      },
    },
    ownerQuestions: { type: 'array', items: { type: 'string' } },
  },
}
const LOOK = {
  type: 'object',
  required: ['stream', 'truth', 'action'],
  properties: {
    stream: { type: 'string' },
    truth: { type: 'string', description: 'what is actually the case, and what you read to know it' },
    action: { type: 'string', enum: ['none', 'restart-runner', 'write-note', 'ask-owner', 'rewrite-brief'] },
    note: { type: 'string', description: 'for write-note: the stream to write to and the text' },
    question: { type: 'string', description: 'for ask-owner: the question, a recommendation, what happens if unanswered' },
  },
}

phase('Overview')
const ov = await agent(
  `In ${repo} run scripts/overview.sh and read proposals/owner-questions.md and status/orchestrator.md (if it exists). Return every stream. ` +
  `Set needsLook=true for a stream when: its runner is STOPPED and it is not parked; its status is WORKING and marked stale (~); its first ` +
  `line starts with BLOCKED; it has open inbox items and its status is DONE; or its status changed since status/orchestrator.md last ` +
  `mentioned it. Say why in one phrase. List the open owner questions (question text only). Read only.`,
  { label: 'overview', phase: 'Overview', schema: OVERVIEW })
if (!ov) throw new Error('the overview did not run')
const look = ov.streams.filter(s => s.needsLook)
log(`${ov.streams.length} streams, ${look.length} need a look: ${look.map(s => s.name).join(', ') || 'none'}`)

const looks = (await pipeline(look, s => agent(
  `Stream "${s.name}" of ${repo} needs a look: ${s.why || 'see its status'} (runner ${s.runner}, status "${s.status}", ${s.ageMinutes} min old, ` +
  `${s.openInbox} open inbox item(s)). Find out what is actually true: read its status file in its worktree, the last 150 lines of ` +
  `logs/${s.name}.log, its open inbox items on main (git -C ${repo} show main:inbox/${s.name}.md), scripts/asks.sh ${s.name}, and its last ` +
  `commits (git -C ${repo} log -5 ws/${s.name}). A status file is what the stream believed when it wrote it: prefer the log and the commits. ` +
  `Then choose one action. restart-runner only if the runner stopped with work left; write-note when another stream or this one needs a ` +
  `request it does not have; ask-owner only for something irreversible, outside the repository or costing money; rewrite-brief when two ` +
  `loops got nowhere. Read only: do not restart, write or commit anything yourself.`,
  { label: `look:${s.name}`, phase: 'Look', schema: LOOK }))).filter(Boolean)

phase('Report')
const report = await agent(
  `Write the orchestrator's report for the owner of ${repo}, in plain short sentences. Lead with what needs them, then what changed, then what ` +
  `you recommend doing now. At most three questions for the owner, most blocking first, each with a recommendation; say how many more are ` +
  `open. Do not repeat anything that needs no action. Facts:\n` +
  `WARNINGS: ${JSON.stringify(ov.warnings || [])}\nSTREAMS: ${JSON.stringify(ov.streams)}\nLOOKS: ${JSON.stringify(looks)}\n` +
  `OPEN OWNER QUESTIONS: ${JSON.stringify(ov.ownerQuestions || [])}`,
  { label: 'report', phase: 'Report' })

return {
  report,
  actions: looks.filter(l => l.action !== 'none').map(l => ({ stream: l.stream, action: l.action, note: l.note, question: l.question })),
  streams: ov.streams.map(s => ({ name: s.name, runner: s.runner, status: s.status })),
  after: 'Carry out the actions (scripts/launch.sh, scripts/note.sh), then update status/orchestrator.md',
}
