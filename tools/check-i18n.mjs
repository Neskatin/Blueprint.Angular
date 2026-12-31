// Checks the translation catalogs (XLIFF 1.2) of every project with an "i18n"
// section in angular.json. The source catalog messages.xlf must be up to date,
// and every translation must contain exactly the same, translated messages.
// Projects without translations are skipped.
import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';

const outputPath = 'dist/i18n-check';
const { projects } = JSON.parse(readFileSync('angular.json', 'utf8'));

const readMessages = (path) =>
  new Map(
    [...readFileSync(path, 'utf8').matchAll(/<trans-unit\b[^>]*\bid="([^"]+)"[^>]*>([\s\S]*?)<\/trans-unit>/g)].map(
      ([, id, body]) => [id, /<target\b[^>]*>\s*\S[\s\S]*?<\/target>/.test(body)],
    ),
  );

const errors = [];
let checked = 0;

for (const [project, { i18n }] of Object.entries(projects)) {
  const catalogs = Object.values(i18n?.locales ?? {}).flatMap((locale) =>
    typeof locale === 'string' || Array.isArray(locale) ? locale : (locale.translation ?? []),
  );
  if (catalogs.length === 0) {
    continue;
  }

  const outFile = `${project}.xlf`;
  const { status } = spawnSync(
    'pnpm',
    ['exec', 'ng', 'extract-i18n', project, `--output-path=${outputPath}`, `--out-file=${outFile}`],
    { stdio: 'inherit' },
  );
  if (status !== 0) {
    process.exit(status ?? 1);
  }

  const messages = readMessages(join(outputPath, outFile));
  const sourceCatalog = join(dirname(catalogs[0]), 'messages.xlf');

  for (const path of [sourceCatalog, ...catalogs]) {
    checked += 1;
    if (!existsSync(path)) {
      errors.push(`${path}: file not found`);
      continue;
    }
    const entries = readMessages(path);
    for (const id of messages.keys()) {
      if (!entries.has(id)) {
        errors.push(`${path}: missing ${id}`);
      } else if (path !== sourceCatalog && !entries.get(id)) {
        errors.push(`${path}: untranslated ${id}`);
      }
    }
    for (const id of entries.keys()) {
      if (!messages.has(id)) {
        errors.push(`${path}: stale ${id}`);
      }
    }
  }
}

if (errors.length > 0) {
  console.error(`Translation catalogs are out of sync:\n  ${errors.join('\n  ')}`);
  process.exit(1);
}

console.log(checked === 0 ? 'No translations configured.' : `Translation catalogs are in sync (${checked} files).`);
