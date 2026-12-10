// Only here because the unit-test builder resolves its environment from a build
// target. The host proof is tests/host.spec.ts.
import { Component } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';

@Component({ selector: 'host-root', standalone: true, template: '' })
class HostRoot {}

bootstrapApplication(HostRoot).catch(() => {});
