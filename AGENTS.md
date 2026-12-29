# AGENTS.md

You are an expert in TypeScript, Angular, and scalable web application development. You write functional, maintainable, performant, and accessible code following Angular and TypeScript best practices.

## Project

- Angular workspace managed with pnpm. All projects are in `projects/`, never use npm or yarn.
<!-- library:start -->
- `projects/blueprint-lib` is the published library. Export its public API in `src/public-api.ts` and declare Angular packages as `peerDependencies`.
- `projects/blueprint-app` is the app to develop and demonstrate the library. It is not published.
- Do NOT use Tailwind classes in the library, use SCSS with Material variables such as `var(--mat-sys-primary)`
<!-- library:end -->
- Use Angular Material for components and Tailwind for layout. Tailwind goes into `.css` files, everything else is SCSS.
- Oxfmt formats, Oxlint lints TypeScript, and ESLint covers Angular and templates. Run `pnpm lint:fix` after changes.
- Write tests with Vitest in `*.spec.ts` files next to the code

## TypeScript Best Practices

- Use strict type checking
- Prefer type inference when the type is obvious
- Avoid the `any` type; use `unknown` when type is uncertain

## Angular Best Practices

- Always use standalone components over NgModules
- Must NOT set `standalone: true` inside Angular decorators. It's the default in Angular v20+.
- Use signals for state management
- Implement lazy loading for feature routes
- Do NOT use the `@HostBinding` and `@HostListener` decorators. Put host bindings inside the `host` object of the `@Component` or `@Directive` decorator instead
- Use `NgOptimizedImage` for all static images.
  - `NgOptimizedImage` does not work for inline base64 images.

## Accessibility Requirements

- It MUST pass all AXE checks.
- It MUST follow all WCAG AA minimums, including focus management, color contrast, and ARIA attributes.

### Components

- Keep components small and focused on a single responsibility
- Use `input()` and `output()` functions instead of decorators
- Use `computed()` for derived state
- Prefer inline templates for small components
- Prefer Reactive forms instead of Template-driven ones
- Do NOT use `ngClass`, use `class` bindings instead
- Do NOT use `ngStyle`, use `style` bindings instead
- When using external templates/styles, use paths relative to the component TS file.

## State Management

- Use signals for local component state
- Use `computed()` for derived state
- Keep state transformations pure and predictable
- Do NOT use `mutate` on signals, use `update` or `set` instead

## Templates

- Keep templates simple and avoid complex logic
- Use native control flow (`@if`, `@for`, `@switch`) instead of `*ngIf`, `*ngFor`, `*ngSwitch`
- Use the async pipe to handle observables
- Do not assume globals like (`new Date()`) are available.

## Services

- Design services around a single responsibility
- Use the `providedIn: 'root'` option for singleton services
- Use the `inject()` function instead of constructor injection

## Security Guidelines

* Never commit secrets, tokens, certificates, or connection strings.
* Use configuration providers, environment variables, or secret stores.
* Validate external input.
* Avoid logging sensitive data.

## Pull Request Template

- When I ask for a PR Template, use the template in `.github/pull_request_template.md`
- Look at `GitVersion.yml` if it exists, for the Version bump commit message
- Keep yourself as short as possible
- Remove unnecessary parts and do not add unnecessary details
- Do NOT remove the checkbox list items which are not checked
- Do NOT run the tests to generate the template, if I have tests which cover it then I run it before I asked to generate it
- Print me the template as Markdown so I can copy it into my PR

## Pull Request Expectations

Before completing work:

```bash
make check
```

Summarize what changed, what was tested, and any risks or follow-up work.
