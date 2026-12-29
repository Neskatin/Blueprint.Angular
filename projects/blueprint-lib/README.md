# @neskatin/blueprint-lib

Blueprint/Boilerplate for Angular projects.

## Installation

The package is hosted on GitHub Packages. Add the feed to the `.npmrc` of your project:

```ini
@neskatin:registry=https://npm.pkg.github.com/
```

Authenticate once per machine with a classic personal access token with the `read:packages` scope:

```bash
pnpm config set "//npm.pkg.github.com/:_authToken" <token>
```

Then install the package:

```bash
pnpm add @neskatin/blueprint-lib
```

## Usage

```ts
import { Component } from '@angular/core';
import { BlueprintLib } from '@neskatin/blueprint-lib';

@Component({
  imports: [BlueprintLib],
  selector: 'app-example',
  template: `<lib-blueprint-lib name="Angular" />`,
})
export class Example {}
```
