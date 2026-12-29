import { Component, signal } from '@angular/core';
import { MatButton } from '@angular/material/button';
import { MatToolbar } from '@angular/material/toolbar';
import { RouterOutlet } from '@angular/router';
// library:start
import { BlueprintLib } from '@neskatin/blueprint-lib';
// library:end

@Component({
  imports: [
    // library:start
    BlueprintLib,
    // library:end
    MatButton,
    MatToolbar,
    RouterOutlet,
  ],
  selector: 'app-root',
  templateUrl: './app.html',
})
export class App {
  protected readonly title = signal('blueprint-app');
  protected readonly count = signal(0);

  protected increment(): void {
    this.count.update((count) => count + 1);
  }
}
