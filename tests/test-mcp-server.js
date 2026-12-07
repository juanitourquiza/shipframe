'use strict';

// Drives `shipframe mcp` over stdio the way an MCP client does.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { spawn } = require('node:child_process');

const root = path.resolve(__dirname, '..');
const cli = path.join(root, 'bin', 'shipframe.js');
const { version } = require(path.join(root, 'package.json'));
const skillCount = fs.readdirSync(path.join(root, 'skills'))
  .filter((name) => fs.existsSync(path.join(root, 'skills', name, 'SKILL.md'))).length;

function startServer() {
  const child = spawn(process.execPath, [cli, 'mcp'], { stdio: ['pipe', 'pipe', 'pipe'] });
  const pending = new Map();
  let buffer = '';
  let nextId = 1;
  child.stdout.setEncoding('utf8');
  child.stdout.on('data', (chunk) => {
    buffer += chunk;
    let newline;
    while ((newline = buffer.indexOf('\n')) >= 0) {
      const line = buffer.slice(0, newline);
      buffer = buffer.slice(newline + 1);
      if (!line.trim()) continue;
      const message = JSON.parse(line); // stdout must carry JSON-RPC only
      const resolve = pending.get(message.id);
      if (resolve) { pending.delete(message.id); resolve(message); }
    }
  });
  const send = (payload) => child.stdin.write(`${JSON.stringify(payload)}\n`);
  return {
    child,
    notify: (method, params) => send({ jsonrpc: '2.0', method, params }),
    raw: (text) => child.stdin.write(`${text}\n`),
    request(method, params) {
      const id = nextId++;
      return new Promise((resolve) => { pending.set(id, resolve); send({ jsonrpc: '2.0', id, method, params }); });
    },
    rawRequest(id, text) {
      return new Promise((resolve) => { pending.set(id, resolve); child.stdin.write(`${text}\n`); });
    },
    close: () => new Promise((resolve) => { child.on('close', resolve); child.stdin.end(); }),
  };
}

test('shipframe mcp speaks MCP over stdio', async (t) => {
  const server = startServer();
  t.after(() => server.child.kill());

  await t.test('initialize negotiates the protocol and advertises capabilities', async () => {
    const res = await server.request('initialize', {
      protocolVersion: '2025-06-18', capabilities: {}, clientInfo: { name: 'test', version: '0' },
    });
    assert.equal(res.result.protocolVersion, '2025-06-18');
    assert.equal(res.result.serverInfo.name, 'shipframe');
    assert.equal(res.result.serverInfo.version, version);
    for (const cap of ['tools', 'prompts', 'resources']) assert.ok(res.result.capabilities[cap], cap);
    assert.match(res.result.instructions, /route/);
    server.notify('notifications/initialized');
  });

  await t.test('an unknown protocol version falls back to one the server supports', async () => {
    const other = startServer();
    const res = await other.request('initialize', { protocolVersion: '1999-01-01', capabilities: {} });
    assert.match(res.result.protocolVersion, /^\d{4}-\d{2}-\d{2}$/);
    assert.notEqual(res.result.protocolVersion, '1999-01-01');
    await other.close();
  });

  await t.test('ping answers with an empty result', async () => {
    assert.deepEqual((await server.request('ping')).result, {});
  });

  await t.test('tools/list exposes list_skills, get_skill and route with input schemas', async () => {
    const { tools } = (await server.request('tools/list')).result;
    assert.deepEqual(tools.map((tool) => tool.name).sort(), ['get_skill', 'list_skills', 'route']);
    for (const tool of tools) {
      assert.equal(tool.inputSchema.type, 'object');
      assert.ok(tool.description.length > 20);
      assert.equal(tool.annotations.readOnlyHint, true);
    }
  });

  await t.test('list_skills returns every skill with its description', async () => {
    const res = await server.request('tools/call', { name: 'list_skills', arguments: {} });
    const { skills } = res.result.structuredContent;
    assert.equal(skills.length, skillCount);
    const review = skills.find((skill) => skill.name === 'code-review');
    assert.match(review.description, /review/i);
    assert.match(res.result.content[0].text, /code-review/);
  });

  await t.test('get_skill returns the SKILL.md body', async () => {
    const res = await server.request('tools/call', { name: 'get_skill', arguments: { name: 'tdd' } });
    assert.equal(res.result.isError, undefined);
    assert.match(res.result.content[0].text, /^---\nname: tdd/);
  });

  await t.test('get_skill rejects unknown names and path traversal as tool errors', async () => {
    for (const name of ['no-such-skill', '../package', '..', 'tdd/../../package.json']) {
      const res = await server.request('tools/call', { name: 'get_skill', arguments: { name } });
      assert.equal(res.result.isError, true, name);
      assert.match(res.result.content[0].text, /Unknown skill/);
    }
  });

  await t.test('route maps work to an intent workflow and its skills', async () => {
    const cases = [
      ['Fix the checkout bug that returns 502 after login', 'bug', 'bug-diagnosis'],
      ['Review this diff before I open a PR', 'code_review', 'code-review'],
      ['Deploy the release to production and prove it', 'release', 'deploy-evidence'],
      ['Add a new feature: team onboarding checklist for the project', 'new_feature', 'feature-discovery'],
      ['Audit the signup form for WCAG accessibility', 'accessibility_audit', 'a11y-auditor'],
      ['Arregla el error del formulario de login', 'bug', 'bug-diagnosis'],
    ];
    for (const [prompt, intent, skill] of cases) {
      const res = await server.request('tools/call', { name: 'route', arguments: { prompt } });
      const routed = res.result.structuredContent;
      assert.equal(routed.intent, intent, prompt);
      assert.ok(routed.skills.includes(skill), `${prompt} → ${routed.skills}`);
      assert.match(routed.workflow, /→|·|^[a-z-]+$/);
      assert.notEqual(routed.decision, 'bypass', prompt);
    }
  });

  await t.test('route leaves ordinary questions alone', async () => {
    const res = await server.request('tools/call', { name: 'route', arguments: { prompt: 'hola' } });
    assert.equal(res.result.structuredContent.decision, 'bypass');
    assert.equal(res.result.structuredContent.intent, null);
    assert.deepEqual(res.result.structuredContent.skills, []);
  });

  await t.test('tools/call validates arguments and names', async () => {
    const missing = await server.request('tools/call', { name: 'route', arguments: {} });
    assert.equal(missing.result.isError, true);
    const unknown = await server.request('tools/call', { name: 'rm_rf', arguments: {} });
    assert.equal(unknown.error.code, -32602);
  });

  await t.test('prompts expose one prompt per skill', async () => {
    const { prompts } = (await server.request('prompts/list')).result;
    assert.equal(prompts.length, skillCount);
    const res = await server.request('prompts/get', { name: 'code-review', arguments: { task: 'the auth diff' } });
    const text = res.result.messages[0].content.text;
    assert.equal(res.result.messages[0].role, 'user');
    assert.match(text, /name: code-review/);
    assert.match(text, /the auth diff/);
    const bad = await server.request('prompts/get', { name: 'nope' });
    assert.equal(bad.error.code, -32602);
  });

  await t.test('resources expose skills and the routing table', async () => {
    const { resources } = (await server.request('resources/list')).result;
    assert.equal(resources.length, skillCount + 1);
    assert.ok(resources.some((r) => r.uri === 'shipframe://routing'));
    const skill = await server.request('resources/read', { uri: 'shipframe://skills/handoff' });
    assert.equal(skill.result.contents[0].mimeType, 'text/markdown');
    assert.match(skill.result.contents[0].text, /name: handoff/);
    const routing = await server.request('resources/read', { uri: 'shipframe://routing' });
    assert.ok(JSON.parse(routing.result.contents[0].text).intents.bug);
    const bad = await server.request('resources/read', { uri: 'shipframe://skills/../../package.json' });
    assert.equal(bad.error.code, -32002);
  });

  await t.test('unknown methods, bad JSON and notifications are handled per JSON-RPC', async () => {
    assert.equal((await server.request('sampling/whatever')).error.code, -32601);
    server.notify('notifications/cancelled', { requestId: 99 }); // must not answer
    assert.equal((await server.rawRequest(null, '{not json')).error.code, -32700);
    // Valid JSON that is not a request object must not crash the server.
    assert.equal((await server.rawRequest(null, '42')).error.code, -32600);
    // The server stays alive and keeps answering after a parse error.
    assert.deepEqual((await server.request('ping')).result, {});
  });

  await t.test('batches answer every request in one array', async () => {
    const other = startServer();
    const reply = new Promise((resolve) => {
      let buf = '';
      other.child.stdout.on('data', (chunk) => {
        buf += chunk;
        const line = buf.split('\n').find((entry) => entry.startsWith('['));
        if (line) resolve(JSON.parse(line));
      });
    });
    other.raw(JSON.stringify([{ jsonrpc: '2.0', id: 'a', method: 'ping' }, { jsonrpc: '2.0', method: 'notifications/initialized' }, { jsonrpc: '2.0', id: 'b', method: 'nope' }]));
    const responses = await reply;
    assert.deepEqual(responses.map((r) => r.id), ['a', 'b']);
    assert.equal(responses[1].error.code, -32601);
    await other.close();
  });

  await t.test('the process exits cleanly when the client closes stdin', async () => {
    const other = startServer();
    await other.request('ping');
    const code = await new Promise((resolve) => { other.child.on('exit', resolve); other.child.stdin.end(); });
    assert.equal(code, 0);
  });

  await server.close();
});

test('server.json matches the npm package for the MCP Registry', () => {
  const pkg = require('../package.json');
  const server = JSON.parse(fs.readFileSync(path.join(root, 'server.json'), 'utf8'));
  assert.equal(server.name, pkg.mcpName);
  assert.match(server.name, /^io\.github\.juanitourquiza\//);
  assert.ok(server.description.length <= 100);
  assert.equal(server.version, pkg.version);
  const [npm] = server.packages;
  assert.equal(npm.registryType, 'npm');
  assert.equal(npm.identifier, pkg.name);
  assert.equal(npm.version, pkg.version);
  assert.equal(npm.transport.type, 'stdio');
  assert.deepEqual(npm.packageArguments, [{ type: 'positional', value: 'mcp' }]);
  assert.ok(pkg.files.includes('server.json'));
});

test('route falls back to quick_task for work without a specific intent', () => {
  const { route } = require('../lib/mcp-server.cjs');
  const routed = route('Please change the timeout setting in the config module of this project');
  assert.notEqual(routed.decision, 'bypass');
  assert.ok(routed.workflow.length > 0);
  assert.ok(routed.skills.length > 0);
});
