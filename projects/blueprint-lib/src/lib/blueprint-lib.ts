import { Component, input } from '@angular/core';

@Component({
  selector: 'lib-blueprint-lib',
  styles: `
    :host {
      display: block;
      color: var(--mat-sys-primary, currentColor);
    }
  `,
  template: `<p>Hello, {{ name() }}!</p>`,
})
export class BlueprintLib {
  readonly name = input.required<string>();
}
