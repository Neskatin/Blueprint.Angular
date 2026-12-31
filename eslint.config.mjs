// ESLint only covers what Oxlint cannot: Angular rules, templates, and accessibility.
// Everything Oxlint already checks (.oxlintrc.json) is turned off at the end.
import { readFileSync } from 'node:fs';

import angular from 'angular-eslint';
import oxlint from 'eslint-plugin-oxlint';
import { defineConfig, globalIgnores } from 'eslint/config';

const { projects } = JSON.parse(readFileSync(new URL('./angular.json', import.meta.url), 'utf8'));

// Every project uses the selector prefix configured in angular.json.
const selectorRules = Object.values(projects).map(({ root, prefix }) => ({
  files: [`${root}/**/*.ts`],
  rules: {
    '@angular-eslint/component-selector': ['error', { type: 'element', prefix, style: 'kebab-case' }],
    '@angular-eslint/directive-selector': ['error', { type: 'attribute', prefix, style: 'camelCase' }],
  },
}));

export default defineConfig(
  globalIgnores(['dist/', 'coverage/', 'out-tsc/', '.angular/']),
  {
    files: ['projects/**/*.ts'],
    extends: [angular.configs.tsRecommended],
    // Lint inline templates like external ones
    processor: angular.processInlineTemplates,
    rules: {
      '@angular-eslint/prefer-host-metadata-property': 'error',
      '@angular-eslint/prefer-output-emitter-ref': 'error',
      '@angular-eslint/prefer-signals': 'error',
    },
  },
  ...selectorRules,
  {
    files: ['projects/**/*.html'],
    extends: [angular.configs.templateRecommended, angular.configs.templateAccessibility],
    rules: {
      '@angular-eslint/template/prefer-control-flow': 'error',
      '@angular-eslint/template/prefer-ngsrc': 'error',
      '@angular-eslint/template/prefer-class-binding': 'error',
    },
  },
  ...oxlint.buildFromOxlintConfigFile('./.oxlintrc.json'),
);
