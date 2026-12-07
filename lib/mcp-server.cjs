'use strict';

// ShipFrame MCP server: exposes the skills, the prompt router and the routing
// table to any MCP client over stdio (newline-delimited JSON-RPC 2.0).
// Dependency-free on purpose so `npx shipframe mcp` starts fast. Read-only:
// it never writes files, runs commands or reaches the network.
const fs = require('node:fs');
const path = require('node:path');
const readline = require('node:readline');
const { classifyPrompt } = require('../hooks/prompt-router-core.cjs');

const packageRoot = path.resolve(__dirname, '..');
const skillsDir = path.join(packageRoot, 'skills');
const { version } = require(path.join(packageRoot, 'package.json'));
const routing = JSON.parse(fs.readFileSync(path.join(packageRoot, 'routing.json'), 'utf8'));

const SUPPORTED_PROTOCOLS = ['2025-06-18', '2025-03-26', '2024-11-05'];
const SKILL_NAME = /^[a-z0-9][a-z0-9-]*$/;

const INSTRUCTIONS = [
  'ShipFrame is a set of disciplined AI coding workflows (plan before coding, failing test first, review, release evidence).',
  'Before substantive work, call `route` with the user request: it returns the intent, the ordered workflow and the skills to follow.',
  'Load each skill with `get_skill` (or the matching prompt / shipframe://skills/<name> resource) and follow it.',
  'Ordinary questions need no workflow; the user\'s explicit instructions always win.',
].join(' ');

// Ordered: the first match wins, so specific intents come before broad ones.
const INTENT_PATTERNS = [
  ['incident', /\b(incident|outage|sev[0-4]|on-?call|postmortem|incidente|ca[ií]da|se cay[oó])\b/i],
  ['security_hardening', /\b(harden(?:ing)?|endurecer|endurecimiento|reforzar la seguridad)\b/i],
  ['security_review', /\b(security|vulnerabilit(?:y|ies)|owasp|cve|seguridad|vulnerabilidad(?:es)?)\b/i],
  ['accessibility_audit', /\b(a11y|accessib\w*|wcag|accesibilidad|screen ?reader|lector de pantalla)\b/i],
  ['design_system', /\b(design[- ]system|design tokens|storybook|sistema de dise[nñ]o)\b/i],
  ['mcp_debugging', /\b(mcp|connector|conector)\b/i],
  ['e2e_test', /\b(e2e|end[- ]to[- ]end|playwright|cypress|browser tests?|pruebas? de extremo)\b/i],
  ['deps_upgrade', /\b(upgrade|bump|update|actualiza\w*)\b.*\b(dependenc\w*|packages?|librar\w*|dependencias|paquetes)\b|\bdependabot\b/i],
  ['api_change', /\b(api contract|breaking change|openapi|graphql schema|endpoint contract|contrato de (?:la )?api)\b/i],
  ['release', /\b(release|deploy\w*|ship it|publish|rollout|desplieg\w*|despliega|lanzamiento|publicar|publica)\b/i],
  ['memory_setup', /\b(set ?up|init\w*|configur\w*|inicializ\w*)\b.*\b(project memory|memoria del proyecto)\b/i],
  ['wiki_management', /\bwiki\b/i],
  ['memory_curate', /\b(project memory|memoria del proyecto|curate memory|curar (?:la )?memoria)\b/i],
  ['handoff', /\b(handoff|hand off|hand-off|traspaso|resumen para (?:otro|la siguiente))\b/i],
  ['evidence_audit', /\b(evidence|claims?|evidencia|afirmaciones)\b/i],
  ['copy_review', /\b(copy|wording|i18n|translations?|microcopy|textos?|traducci[oó]n(?:es)?|redacci[oó]n)\b/i],
  ['research', /\b(research|compare (?:libraries|frameworks|options)|which library|investiga(?:r)? (?:la )?(?:documentaci[oó]n|docs))\b/i],
  ['bug', /\b(bug|fix|broken|failing|fails?|crash\w*|regression|error|returns?\s+[45]\d\d|arregl\w*|corrig\w*|falla|no funciona|regresi[oó]n)\b/i],
  ['code_review', /\b(review|code review|revisa\w*|revisi[oó]n)\b/i],
  ['refactor', /\b(refactor\w*|restructure|clean ?up|extract (?:a |the )?(?:module|class|function)|reestructura\w*)\b/i],
  ['new_feature', /\b(new feature|feature|idea|funcionalidad|nueva funci[oó]n|user story|historia de usuario)\b/i],
  ['implementation', /\b(implement\w*|build|add|create|integrate|construir|construye|agrega\w*|crea\w*|integra\w*)\b/i],
];

let skillCache;
function skills() {
  if (skillCache) return skillCache;
  skillCache = fs.readdirSync(skillsDir)
    .filter((name) => SKILL_NAME.test(name) && fs.existsSync(path.join(skillsDir, name, 'SKILL.md')))
    .sort()
    .map((name) => ({ name, description: frontmatterField(readSkill(name), 'description') }));
  return skillCache;
}

function readSkill(name) {
  return fs.readFileSync(path.join(skillsDir, name, 'SKILL.md'), 'utf8');
}

function frontmatterField(text, field) {
  const match = /^---\n([\s\S]*?)\n---/.exec(text);
  if (!match) return '';
  const line = match[1].split('\n').find((entry) => entry.startsWith(`${field}:`));
  if (!line) return '';
  return line.slice(field.length + 1).trim().replace(/^(['"])(.*)\1$/, '$2');
}

function findSkill(name) {
  if (typeof name !== 'string' || !SKILL_NAME.test(name)) return undefined;
  return skills().find((skill) => skill.name === name);
}

function workflowSkills(workflow) {
  const known = new Set(skills().map((skill) => skill.name));
  const tokens = String(workflow).match(/[a-z0-9]+(?:-[a-z0-9]+)+|[a-z0-9]+/g) || [];
  const expanded = [];
  for (const token of tokens) {
    const names = known.has(token) ? [token] : aliasesFor(token);
    for (const name of names) if (known.has(name) && !expanded.includes(name)) expanded.push(name);
  }
  return expanded;
}

// Agent names in a workflow ("quality-assurance-agent") resolve to the skill they wrap.
function aliasesFor(token) {
  const hits = Object.entries(routing.aliases || {}).filter(([, agents]) => agents.includes(token)).map(([skill]) => skill);
  if (routing.qa_gate?.tokens?.includes(token)) hits.push('tdd');
  return hits;
}

function route(prompt) {
  const result = classifyPrompt(prompt);
  if (result.decision === 'bypass') {
    return { decision: 'bypass', reason: result.reason, intent: null, workflow: '', skills: [], guidance: 'No ShipFrame workflow needed: answer directly.' };
  }
  const match = INTENT_PATTERNS.find(([, pattern]) => pattern.test(prompt));
  const intent = match && routing.intents[match[0]] ? match[0] : 'quick_task';
  const workflow = routing.intents[intent] || '';
  return {
    decision: result.decision,
    reason: result.reason,
    intent,
    workflow,
    skills: workflowSkills(workflow),
    guidance: result.decision === 'route'
      ? 'Follow the workflow in order: load each skill with get_skill and apply it. Skip steps that clearly do not apply (for example TDD for non-code changes). The user\'s explicit instructions take precedence.'
      : 'This may benefit from the workflow. Confirm scope, then use the smallest relevant skill. The user\'s explicit instructions take precedence.',
  };
}

const TOOLS = [
  {
    name: 'route',
    title: 'Route a request to a ShipFrame workflow',
    description: 'Classify a user request and return the ShipFrame intent, the ordered workflow and the skills to load. Call it before substantive coding, review, release or planning work.',
    inputSchema: {
      type: 'object',
      properties: { prompt: { type: 'string', description: 'The user request, verbatim.' } },
      required: ['prompt'],
      additionalProperties: false,
    },
  },
  {
    name: 'list_skills',
    title: 'List ShipFrame skills',
    description: 'List every ShipFrame skill with its one-line description, to find the right workflow by name.',
    inputSchema: { type: 'object', properties: {}, additionalProperties: false },
  },
  {
    name: 'get_skill',
    title: 'Get a ShipFrame skill',
    description: 'Return the full SKILL.md instructions for one ShipFrame skill (for example code-review, tdd, plan-expert, deploy-evidence). Follow them to run the workflow.',
    inputSchema: {
      type: 'object',
      properties: { name: { type: 'string', description: 'Skill name from list_skills or route.' } },
      required: ['name'],
      additionalProperties: false,
    },
  },
].map((tool) => ({ ...tool, annotations: { readOnlyHint: true, openWorldHint: false } }));

class RpcError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

const toolError = (text) => ({ content: [{ type: 'text', text }], isError: true });
const toolResult = (data, text) => ({ content: [{ type: 'text', text }], structuredContent: data });

function callTool(params = {}) {
  const args = params.arguments || {};
  switch (params.name) {
    case 'route': {
      if (typeof args.prompt !== 'string' || !args.prompt.trim()) return toolError('`prompt` must be a non-empty string.');
      const routed = route(args.prompt);
      const text = routed.intent
        ? `Intent: ${routed.intent} (${routed.decision})\nWorkflow: ${routed.workflow}\nSkills: ${routed.skills.join(', ')}\n${routed.guidance}`
        : routed.guidance;
      return toolResult(routed, text);
    }
    case 'list_skills': {
      const list = skills();
      return toolResult({ skills: list }, list.map((skill) => `- ${skill.name}: ${skill.description}`).join('\n'));
    }
    case 'get_skill': {
      const skill = findSkill(args.name);
      if (!skill) return toolError(`Unknown skill: ${String(args.name)}. Call list_skills for valid names.`);
      return { content: [{ type: 'text', text: readSkill(skill.name) }] };
    }
    default:
      throw new RpcError(-32602, `Unknown tool: ${String(params.name)}`);
  }
}

function getPrompt(params = {}) {
  const skill = findSkill(params.name);
  if (!skill) throw new RpcError(-32602, `Unknown prompt: ${String(params.name)}`);
  const task = typeof params.arguments?.task === 'string' ? params.arguments.task.trim() : '';
  const text = `Follow the ShipFrame \`${skill.name}\` skill below.${task ? `\n\nTask: ${task}` : ''}\n\n${readSkill(skill.name)}`;
  return { description: skill.description, messages: [{ role: 'user', content: { type: 'text', text } }] };
}

function readResource(params = {}) {
  const uri = String(params.uri || '');
  if (uri === 'shipframe://routing') {
    return { contents: [{ uri, mimeType: 'application/json', text: JSON.stringify(routing, null, 2) }] };
  }
  const match = /^shipframe:\/\/skills\/([^/]+)$/.exec(uri);
  const skill = match && findSkill(match[1]);
  if (!skill) throw new RpcError(-32002, `Resource not found: ${uri}`);
  return { contents: [{ uri, mimeType: 'text/markdown', text: readSkill(skill.name) }] };
}

const HANDLERS = {
  initialize: (params = {}) => ({
    protocolVersion: SUPPORTED_PROTOCOLS.includes(params.protocolVersion) ? params.protocolVersion : SUPPORTED_PROTOCOLS[0],
    capabilities: { tools: {}, prompts: {}, resources: {} },
    serverInfo: { name: 'shipframe', title: 'ShipFrame', version },
    instructions: INSTRUCTIONS,
  }),
  ping: () => ({}),
  'tools/list': () => ({ tools: TOOLS }),
  'tools/call': callTool,
  'prompts/list': () => ({
    prompts: skills().map((skill) => ({
      name: skill.name,
      description: skill.description,
      arguments: [{ name: 'task', description: 'What to apply the skill to (optional).', required: false }],
    })),
  }),
  'prompts/get': getPrompt,
  'resources/list': () => ({
    resources: [
      { uri: 'shipframe://routing', name: 'routing', title: 'ShipFrame routing table', description: 'Intents and the ordered workflow for each.', mimeType: 'application/json' },
      ...skills().map((skill) => ({ uri: `shipframe://skills/${skill.name}`, name: skill.name, description: skill.description, mimeType: 'text/markdown' })),
    ],
  }),
  'resources/templates/list': () => ({ resourceTemplates: [] }),
  'resources/read': readResource,
};

function handle(message) {
  if (!message || typeof message !== 'object' || message.jsonrpc !== '2.0' || typeof message.method !== 'string') {
    const id = message && typeof message === 'object' && 'id' in message ? message.id ?? null : null;
    return { jsonrpc: '2.0', id, error: { code: -32600, message: 'Invalid Request' } };
  }
  const isNotification = !('id' in message);
  if (isNotification) return null; // initialized, cancelled, progress: nothing to answer
  const handler = HANDLERS[message.method];
  if (!handler) return { jsonrpc: '2.0', id: message.id, error: { code: -32601, message: `Method not found: ${message.method}` } };
  try {
    return { jsonrpc: '2.0', id: message.id, result: handler(message.params) };
  } catch (error) {
    const code = error instanceof RpcError ? error.code : -32603;
    return { jsonrpc: '2.0', id: message.id, error: { code, message: error.message } };
  }
}

function serve({ input = process.stdin, output = process.stdout } = {}) {
  const write = (response) => { if (response) output.write(`${JSON.stringify(response)}\n`); };
  const lines = readline.createInterface({ input, crlfDelay: Infinity });
  lines.on('line', (line) => {
    if (!line.trim()) return;
    let message;
    try {
      message = JSON.parse(line);
    } catch {
      write({ jsonrpc: '2.0', id: null, error: { code: -32700, message: 'Parse error' } });
      return;
    }
    if (Array.isArray(message)) {
      // JSON-RPC batches were dropped from MCP in 2025-06-18; still answer older clients.
      if (!message.length) { write({ jsonrpc: '2.0', id: null, error: { code: -32600, message: 'Invalid Request' } }); return; }
      const responses = message.map(handle).filter(Boolean);
      if (responses.length) write(responses);
      return;
    }
    try {
      write(handle(message));
    } catch (error) {
      write({ jsonrpc: '2.0', id: null, error: { code: -32603, message: error.message } });
    }
  });
  return new Promise((resolve) => lines.on('close', resolve));
}

module.exports = { serve, route, handle, INTENT_PATTERNS };
