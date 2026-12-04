/**
 * Lists every tool the Playwright MCP server exposes, not just the curated ones.
 *
 * The agent narrows the server's surface to CURATED_TOOLS, and that filter drops
 * a name it cannot find without saying so. This script exists to answer the
 * question the filter hides: what does the server actually offer, and which of
 * the curated names are real?
 *
 * Run: npm run list:tools
 */
import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { StdioClientTransport } from '@modelcontextprotocol/sdk/client/stdio.js';
import { fileURLToPath } from 'node:url';

import { CURATED_TOOLS } from '../src/mcp/playwright.js';

const serverEntry = fileURLToPath(new URL('../node_modules/@playwright/mcp/cli.js', import.meta.url));

const transport = new StdioClientTransport({
	command: process.execPath,
	args: [serverEntry, '--isolated', '--headless', '--browser', 'chromium', '--caps=testing'],
	stderr: 'pipe',
});

const client = new Client({ name: 'list-tools', version: '0.1.0' });
await client.connect(transport);

const { tools } = await client.listTools();
const names = tools.map((tool) => tool.name).sort();

console.log(`\n${names.length} tools exposed by the server:\n`);
for (const tool of tools.sort((a, b) => a.name.localeCompare(b.name))) {
	const curated = (CURATED_TOOLS as readonly string[]).includes(tool.name) ? '*' : ' ';
	const firstLine = (tool.description ?? '').split('\n')[0]?.trim() ?? '';
	console.log(` ${curated} ${tool.name.padEnd(32)} ${firstLine}`);
}

const missing = (CURATED_TOOLS as readonly string[]).filter((name) => !names.includes(name));
console.log(`\n* = in CURATED_TOOLS (${CURATED_TOOLS.length} of ${names.length})`);

if (missing.length > 0) {
	console.log(`\ncurated names the server does not offer: ${missing.join(', ')}`);
	process.exitCode = 1;
} else {
	console.log('every curated name exists on the server');
}

await client.close();
