import { ComponentFixture, TestBed } from '@angular/core/testing';

import { App } from './app';

describe('App', () => {
  let fixture: ComponentFixture<App>;
  let element: HTMLElement;

  beforeEach(async () => {
    fixture = TestBed.createComponent(App);
    element = fixture.nativeElement;
    await fixture.whenStable();
  });

  it('should render the title', () => {
    expect(element.querySelector('h1')?.textContent).toContain('blueprint-app');
  });

  it('should count clicks', async () => {
    element.querySelector('button')?.click();
    await fixture.whenStable();

    expect(element.querySelector('p[aria-live]')?.textContent).toContain('Clicked 1 times');
  });
});
