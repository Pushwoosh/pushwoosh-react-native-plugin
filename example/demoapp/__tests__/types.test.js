/**
 * @format
 */

import fs from 'fs';
import path from 'path';

const ROOT = path.resolve(__dirname, '../../..');

const wrapperMethods = () => {
  const source = fs.readFileSync(path.join(ROOT, 'index.js'), 'utf8');
  const classBody = source.slice(source.indexOf('class PushNotification {'));
  return new Set(Array.from(classBody.matchAll(/^(?:\t| {4})([a-zA-Z]+)\(/gm), m => m[1]));
};

const declaredMethods = () => {
  const source = fs.readFileSync(path.join(ROOT, 'index.d.ts'), 'utf8');
  const iface = source.slice(source.indexOf('interface Pushwoosh {'));
  return new Set(Array.from(iface.matchAll(/^\s+([a-zA-Z]+)\(/gm), m => m[1]));
};

// Method names of an object literal / type literal block that starts at `head`.
const blockMethods = (source, head) => {
  const start = source.indexOf(head);
  const block = source.slice(start, source.indexOf('\n};', start));
  return new Set(Array.from(block.matchAll(/^\s+([a-zA-Z]+)\(/gm), m => m[1]));
};

describe('TypeScript definitions of the inline entry point', () => {
  const js = () => fs.readFileSync(path.join(ROOT, 'inline.js'), 'utf8');
  const dts = () => fs.readFileSync(path.join(ROOT, 'inline.d.ts'), 'utf8');

  it('declare every method of PushwooshInline and nothing else', () => {
    const wrapper = [...blockMethods(js(), 'export const PushwooshInline = {')].sort();
    const declared = [...blockMethods(dts(), 'export const PushwooshInline: {')].sort();
    expect(wrapper.length).toBeGreaterThan(8);
    expect(declared).toEqual(wrapper);
  });

  it('declare the component, the error and its codes', () => {
    expect(js()).toMatch(/export function PushwooshInlineSlot\(/);
    expect(dts()).toMatch(/export const PushwooshInlineSlot: ComponentType<PushwooshInlineSlotProps>/);
    expect(js()).toMatch(/export class PushwooshInlineError extends Error/);
    expect(dts()).toMatch(/export class PushwooshInlineError extends Error/);
    const codes = Array.from(js().matchAll(/^PushwooshInlineError\.([A-Z_]+) = (\d);/gm), m => `${m[1]}: ${m[2]}`);
    expect(codes).toHaveLength(6);
    codes.forEach(code => expect(dts()).toContain(`static readonly ${code};`));
  });
});

describe('TypeScript definitions', () => {
  it('declare every public method of the JS wrapper and nothing else', () => {
    const wrapper = [...wrapperMethods()].sort();
    const declared = [...declaredMethods()].sort();
    expect(wrapper.length).toBeGreaterThan(40);
    expect(declared).toEqual(wrapper);
  });

  it('declare the RichMediaStyle constants', () => {
    const source = fs.readFileSync(path.join(ROOT, 'index.d.ts'), 'utf8');
    expect(source).toMatch(/RichMediaStyle:\s*\{\s*MODAL:\s*number;\s*LEGACY:\s*number;?\s*\}/);
  });

  it('type the InboxKit style keys and the inboxMessageTap payload', () => {
    const source = fs.readFileSync(path.join(ROOT, 'index.d.ts'), 'utf8');
    const keys = [
      'swipeToDeleteEnabled',
      'automaticReadOnDisplay',
      'automaticReadOnDisappear',
      'enableDarkTheme',
      'pinningEnabled',
      'pinIndicatorVisible',
      'pinIndicatorColor',
      'pinIndicatorImage',
      'inlineButtonsEnabled',
      'buttonTextColor',
      'buttonBackgroundColor',
      'buttonFontSize',
      'buttonCornerRadius',
      'handleMessageTap',
      'barTitle',
    ];
    keys.forEach(key => expect(source).toMatch(new RegExp(`\\b${key}\\?:`)));
    expect(source).toMatch(/InboxMessageTapEvent\s*=/);
    expect(source).toMatch(/tappedButton\?:/);
  });
});
