import { TestBed } from '@angular/core/testing';

import { BlueprintLib } from './blueprint-lib';

describe('BlueprintLib', () => {
  it('should greet by name', async () => {
    const fixture = TestBed.createComponent(BlueprintLib);
    fixture.componentRef.setInput('name', 'Angular');
    await fixture.whenStable();

    expect(fixture.nativeElement.textContent).toContain('Hello, Angular!');
  });
});
