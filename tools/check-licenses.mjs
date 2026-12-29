// Fails if a production dependency (direct or transitive) has a license that is
// not listed in licenses-allowed.json.
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';

const allowed = new Set(JSON.parse(readFileSync('licenses-allowed.json', 'utf8')));
const output = execFileSync('pnpm', ['licenses', 'list', '--prod', '--json'], {
  encoding: 'utf8',
  maxBuffer: 64 * 1024 * 1024,
});

const packagesByLicense = JSON.parse(output);
const violations = Object.entries(packagesByLicense).filter(([license]) => !allowed.has(license));

for (const [license, packages] of violations) {
  for (const { name, versions } of packages) {
    console.error(`License not allowed: ${license} (${name}@${versions.join(', ')})`);
  }
}

if (violations.length > 0) {
  process.exit(1);
}

const count = Object.values(packagesByLicense).flat().length;
console.log(`All licenses are allowed (${count} production packages).`);
