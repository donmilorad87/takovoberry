// Copies the version from package.json into the plugin's "Version:" header, so WordPress shows the released version.
// Runs as the npm "version" hook: `npm version patch|minor|major` bumps package.json, runs this, then commits both and tags vX.Y.Z.
import { readFileSync, writeFileSync } from 'node:fs';

const pluginFile = 'backend/blueberry-rest-api/blueberry-rest-api.php';
const { version } = JSON.parse(readFileSync('package.json', 'utf8'));
const source = readFileSync(pluginFile, 'utf8');
const header = /^(\s*\*\s*Version:\s*)\S+/m;

if (!/^\d+\.\d+\.\d+$/.test(version)) throw new Error(`package.json version "${version}" is not X.Y.Z`);
if (!header.test(source)) throw new Error(`No " * Version:" header in ${pluginFile}`);

writeFileSync(pluginFile, source.replace(header, `$1${version}`));
console.log(`${pluginFile}: Version ${version}`);
