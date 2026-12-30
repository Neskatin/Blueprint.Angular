// Checks the licenses of all production dependencies (direct and transitive).
// The npm counterpart of nuget-license, configured by these files:
//   npm-allowed-types.json       SPDX identifiers of the allowed licenses
//   npm-ignored-packages.json    Package names to skip, "*" matches any characters (optional)
//   npm-package-overrides.json   Corrected licenses, [{ "Id", "Version", "License", "LicenseUrl" }] (optional)
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';

const readList = (path, isValid, expected) => {
  const list = JSON.parse(readFileSync(path, 'utf8'));
  if (!Array.isArray(list) || !list.every(isValid)) {
    console.error(`${path}: expected an array of ${expected}`);
    process.exit(1);
  }
  return list;
};
const readOptionalList = (path, ...args) => (existsSync(path) ? readList(path, ...args) : []);
const isText = (value) => typeof value === 'string' && value.trim() !== '';

const allowed = new Set(readList('npm-allowed-types.json', isText, 'license identifiers'));
const ignored = readOptionalList('npm-ignored-packages.json', isText, 'package names').map(
  (pattern) => new RegExp(`^${pattern.split('*').map(RegExp.escape).join('.*')}$`),
);
const overrides = new Map(
  readOptionalList(
    'npm-package-overrides.json',
    (entry) => isText(entry?.Id) && isText(entry.Version) && isText(entry.License),
    'objects with Id, Version, and License',
  ).map(({ Id, Version, License }) => [`${Id}@${Version}`, License]),
);

// Evaluates SPDX expressions: OR needs one allowed license, AND needs all of them.
// AND binds stronger than OR. Anything that is not a valid expression is not allowed.
const isAllowed = (expression) => {
  if (allowed.has(expression)) {
    return true;
  }
  const tokens = expression.match(/[()]|[^\s()]+/g) ?? [];
  let position = 0;
  let valid = true;
  const accept = (token) => tokens[position] === token && ++position > 0;

  const parseLicense = () => {
    if (accept('(')) {
      const result = parseOr();
      valid &&= accept(')');
      return result;
    }
    let license = tokens[position++];
    valid &&= license !== undefined && !['(', ')', 'AND', 'OR', 'WITH'].includes(license);
    // An exception is part of the license: "Apache-2.0 WITH LLVM-exception"
    if (accept('WITH')) {
      license += ` WITH ${tokens[position++]}`;
    }
    return allowed.has(license);
  };
  const parseAnd = () => {
    let result = parseLicense();
    while (accept('AND')) {
      result = parseLicense() && result;
    }
    return result;
  };
  const parseOr = () => {
    let result = parseAnd();
    while (accept('OR')) {
      result = parseAnd() || result;
    }
    return result;
  };

  const result = parseOr();
  return valid && position === tokens.length && result;
};

const output = execFileSync('pnpm', ['licenses', 'list', '--prod', '--json'], {
  encoding: 'utf8',
  maxBuffer: 64 * 1024 * 1024,
});
const packages = Object.entries(JSON.parse(output)).flatMap(([license, entries]) =>
  entries.flatMap(({ name, versions }) => versions.map((version) => ({ name, id: `${name}@${version}`, license }))),
);

const checked = packages
  .filter(({ name }) => !ignored.some((pattern) => pattern.test(name)))
  .map(({ id, license }) => ({ id, license: overrides.get(id) ?? license }));
const violations = checked.filter(({ license }) => !isAllowed(license));

for (const { id, license } of violations) {
  console.error(`License not allowed: ${license} (${id})`);
}

if (violations.length > 0) {
  process.exit(1);
}

console.log(
  `All licenses are allowed (${checked.length} production packages, ${packages.length - checked.length} ignored).`,
);
