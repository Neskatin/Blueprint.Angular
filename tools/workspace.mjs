// Runs an Angular target for every project in angular.json, libraries first.
//
//   node tools/workspace.mjs build            all projects
//   node tools/workspace.mjs test my-lib      only the given projects
import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';

const readJson = (path) => JSON.parse(readFileSync(path, 'utf8'));

const targetArgs = {
  build: () => [],
  // The pipeline collects **/junit*.xml and coverage/
  test: (project) => [
    '--watch=false',
    '--coverage',
    '--coverage-reporters=text-summary',
    '--coverage-reporters=cobertura',
    '--coverage-reporters=html',
    '--reporters=default',
    '--reporters=junit',
    `--output-file=test-results/junit-${project}.xml`,
  ],
};

const [target, ...selected] = process.argv.slice(2);
const { projects } = readJson('angular.json');

if (!Object.hasOwn(targetArgs, target)) {
  console.error(`Usage: node tools/workspace.mjs <${Object.keys(targetArgs).join('|')}> [project...]`);
  process.exit(1);
}

const unknown = selected.filter((name) => !Object.hasOwn(projects, name));
if (unknown.length > 0) {
  console.error(`Unknown project: ${unknown.join(', ')}. Available: ${Object.keys(projects).join(', ')}`);
  process.exit(1);
}

// Libraries have a package.json. Its name and dependencies define the build order.
const manifests = new Map();
for (const [name, { root, projectType }] of Object.entries(projects)) {
  const path = `${root}/package.json`;
  if (projectType === 'library' && existsSync(path)) {
    manifests.set(name, readJson(path));
  }
}

const ordered = new Set();
const visiting = new Set();
const visit = (name) => {
  if (ordered.has(name)) {
    return;
  }
  if (visiting.has(name)) {
    console.error(`Circular dependency between libraries: ${[...visiting, name].join(' -> ')}`);
    process.exit(1);
  }
  visiting.add(name);
  const manifest = manifests.get(name);
  const dependencies = { ...manifest?.dependencies, ...manifest?.peerDependencies };
  for (const [other, { name: packageName }] of manifests) {
    if (other !== name && Object.hasOwn(dependencies, packageName)) {
      visit(other);
    }
  }
  visiting.delete(name);
  ordered.add(name);
};
for (const name of [...manifests.keys(), ...Object.keys(projects)]) {
  visit(name);
}

const names = [...ordered].filter(
  (name) => projects[name].architect?.[target] && (selected.length === 0 || selected.includes(name)),
);

for (const name of names) {
  console.log(`\n==> ng ${target} ${name}`);
  const { status } = spawnSync('pnpm', ['exec', 'ng', target, name, ...targetArgs[target](name)], {
    stdio: 'inherit',
  });
  if (status !== 0) {
    process.exit(status ?? 1);
  }
}
