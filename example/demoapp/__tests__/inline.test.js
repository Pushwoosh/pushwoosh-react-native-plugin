/**
 * @format
 */

import React from 'react';
import ReactTestRenderer from 'react-test-renderer';
import {AccessibilityInfo, DeviceEventEmitter} from 'react-native';

// The native module is faked at TurboModuleRegistry, as in __tests__/plugin.test.js: the inline
// facade runs for real between the test and the fake.
jest.mock('react-native/Libraries/TurboModule/TurboModuleRegistry', () => {
  const actual = jest.requireActual(
    'react-native/Libraries/TurboModule/TurboModuleRegistry',
  );
  return {
    ...actual,
    get: name =>
      name === 'PushwooshPlugin'
        ? global.__pushwooshNativeModule
        : actual.get(name),
  };
});

const makeNative = (overrides = {}) => ({
  requestInlineSlots: jest.fn(() => Promise.resolve(null)),
  getInlineBanner: jest.fn(() => Promise.resolve(null)),
  trackInlineShown: jest.fn(() => Promise.resolve(null)),
  trackInlineClick: jest.fn(() => Promise.resolve(null)),
  dismissInlineBanner: jest.fn(() => Promise.resolve(null)),
  setInlineColorScheme: jest.fn(() => Promise.resolve(null)),
  getInlineColorScheme: jest.fn(() => Promise.resolve('app')),
  ...overrides,
});

const loadInline = native => {
  global.__pushwooshNativeModule = native;
  let inline;
  jest.isolateModules(() => {
    jest.doMock('react', () => React);
    inline = require('pushwoosh-react-native-plugin/inline');
  });
  return inline;
};

// What Pushwoosh.mm sends for a banner: NSNull for a missing html, expireDate as
// timeIntervalSince1970 (a double), isTest as a boolean NSNumber.
const iosBanner = {
  slotId: 'home_top',
  bannerId: 'b-1',
  version: 7,
  format: 'native',
  html: null,
  payload: {title: 'Sale'},
  expireDate: 1893456000,
  isTest: true,
};

// What PushwooshPlugin.java sends for the same banner: the SDK's Long seconds through putDouble.
// The SDK keeps only string payload values; a number here proves the JS model drops the rest too.
const androidBanner = {
  slotId: 'home_top',
  bannerId: 'b-1',
  version: 7,
  format: 'native',
  html: null,
  payload: {title: 'Sale', count: 3},
  expireDate: 1893456000.0,
  isTest: true,
};

const expectedBanner = {
  slotId: 'home_top',
  bannerId: 'b-1',
  version: 7,
  format: 'native',
  html: null,
  payload: {title: 'Sale'},
  expireDate: new Date('2030-01-01T00:00:00Z'),
  isTest: true,
};

afterEach(() => {
  delete global.__pushwooshNativeModule;
  DeviceEventEmitter.removeAllListeners();
  jest.restoreAllMocks();
  jest.useRealTimers();
});

describe('PushwooshInline data API', () => {
  it('forwards each call to its native method with the arguments', async () => {
    const native = makeNative();
    const {PushwooshInline} = loadInline(native);

    await PushwooshInline.requestSlots(['home_top', 'cart']);
    await PushwooshInline.banner('home_top');
    await PushwooshInline.trackShown('home_top', 'b-1');
    await PushwooshInline.trackClick('home_top', 'b-1', 'cta');
    await PushwooshInline.trackClick('home_top', 'b-1');
    await PushwooshInline.dismiss('home_top', 'b-1');
    await PushwooshInline.setColorScheme('dark');

    expect(native.requestInlineSlots).toHaveBeenCalledWith(['home_top', 'cart']);
    expect(native.getInlineBanner).toHaveBeenCalledWith('home_top');
    expect(native.trackInlineShown).toHaveBeenCalledWith('home_top', 'b-1');
    expect(native.trackInlineClick).toHaveBeenNthCalledWith(1, 'home_top', 'b-1', 'cta');
    expect(native.trackInlineClick).toHaveBeenNthCalledWith(2, 'home_top', 'b-1', null);
    expect(native.dismissInlineBanner).toHaveBeenCalledWith('home_top', 'b-1');
    expect(native.setInlineColorScheme).toHaveBeenCalledWith('dark');
  });

  it('reads the color scheme from native', async () => {
    const {PushwooshInline} = loadInline(
      makeNative({getInlineColorScheme: jest.fn(() => Promise.resolve('system'))}),
    );

    await expect(PushwooshInline.getColorScheme()).resolves.toBe('system');
  });

  it.each([
    ['iOS', iosBanner],
    ['Android', androidBanner],
  ])('builds the same banner model from the %s answer', async (_, raw) => {
    const {PushwooshInline} = loadInline(
      makeNative({getInlineBanner: jest.fn(() => Promise.resolve(raw))}),
    );

    await expect(PushwooshInline.banner('home_top')).resolves.toEqual(expectedBanner);
  });

  it('gives null for an empty slot and keeps a banner without expiry and format', async () => {
    const control = {
      slotId: 'cart',
      bannerId: 'c-1',
      version: 1,
      format: '',
      html: null,
      payload: {},
      expireDate: null,
      isTest: false,
    };
    const getInlineBanner = jest
      .fn()
      .mockResolvedValueOnce(null)
      .mockResolvedValueOnce(control);
    const {PushwooshInline} = loadInline(makeNative({getInlineBanner}));

    await expect(PushwooshInline.banner('cart')).resolves.toBeNull();
    await expect(PushwooshInline.banner('cart')).resolves.toEqual(control);
  });
});

describe('PushwooshInline errors', () => {
  // How a rejected native promise reaches JS: an Error with the code the native side passed.
  const nativeRejection = (code, message) =>
    Object.assign(new Error(message), {code});

  it.each([
    ['an inline error code', '3', 'Rate limited', 3, 'Rate limited'],
    [
      'an iOS transport error',
      '0',
      'NSURLErrorDomain -1009: The Internet connection appears to be offline.',
      0,
      'NSURLErrorDomain -1009: The Internet connection appears to be offline.',
    ],
    [
      'the iOS module missing',
      '0',
      'Inline banners need the PushwooshInApp module of the Pushwoosh iOS SDK 7.3.1 or later: the Swift package with in_app: true.',
      0,
      'Inline banners need the PushwooshInApp module of the Pushwoosh iOS SDK 7.3.1 or later: the Swift package with in_app: true.',
    ],
    ['an Android owner change', '5', 'User change is not confirmed', 5, 'User change is not confirmed'],
    ['a code outside 0-5', 'E_UNKNOWN', 'Something', 0, 'Something'],
  ])('rejects requestSlots with PushwooshInlineError for %s', async (_, code, message, jsCode, jsMessage) => {
    const {PushwooshInline, PushwooshInlineError} = loadInline(
      makeNative({
        requestInlineSlots: jest.fn(() => Promise.reject(nativeRejection(code, message))),
      }),
    );

    const error = await PushwooshInline.requestSlots(['home_top']).catch(e => e);

    expect(error).toBeInstanceOf(PushwooshInlineError);
    expect(error).toBeInstanceOf(Error);
    expect(error.code).toBe(jsCode);
    expect(error.message).toBe(jsMessage);
  });

  it('names the codes the same as the native SDKs', () => {
    const {PushwooshInlineError} = loadInline(makeNative());

    expect([
      PushwooshInlineError.OTHER,
      PushwooshInlineError.INVALID_ARGUMENT,
      PushwooshInlineError.ENDPOINT_UNAVAILABLE,
      PushwooshInlineError.RATE_LIMITED,
      PushwooshInlineError.INVALID_RESPONSE,
      PushwooshInlineError.OWNER_CHANGED,
    ]).toEqual([0, 1, 2, 3, 4, 5]);
  });
});

describe('PushwooshInline events', () => {
  it.each([
    ['onSlotUpdated', 'inlineSlotUpdated'],
    ['onSlotShown', 'inlineSlotShown'],
    ['onSlotClicked', 'inlineSlotClicked'],
    ['onSlotDismissed', 'inlineSlotDismissed'],
  ])('%s delivers the %s device event as the JS model', (method, eventName) => {
    const {PushwooshInline} = loadInline(makeNative());
    const listener = jest.fn();
    PushwooshInline[method](listener);

    DeviceEventEmitter.emit(eventName, {slotId: 'home_top', banner: iosBanner, elementId: 'cta'});

    expect(listener).toHaveBeenCalledTimes(1);
    expect(listener).toHaveBeenCalledWith({slotId: 'home_top', banner: expectedBanner, elementId: 'cta'});
  });

  it('gives a slot that became empty as a null banner and no element', () => {
    const {PushwooshInline} = loadInline(makeNative());
    const listener = jest.fn();
    PushwooshInline.onSlotUpdated(listener);

    DeviceEventEmitter.emit('inlineSlotUpdated', {slotId: 'home_top', banner: null, elementId: null});

    expect(listener).toHaveBeenCalledWith({slotId: 'home_top', banner: null, elementId: null});
  });

  it('stops delivering once the subscription is removed', () => {
    const {PushwooshInline} = loadInline(makeNative());
    const listener = jest.fn();
    const subscription = PushwooshInline.onSlotShown(listener);

    subscription.remove();
    DeviceEventEmitter.emit('inlineSlotShown', {slotId: 'home_top', banner: iosBanner, elementId: null});

    expect(listener).not.toHaveBeenCalled();
  });
});

describe('PushwooshInlineSlot', () => {
  const render = async element => {
    let tree;
    await ReactTestRenderer.act(() => {
      tree = ReactTestRenderer.create(element);
    });
    return tree;
  };

  const nativeSlot = tree => tree.root.findByType('PushwooshInlineSlotView');
  // The height the slot takes in the layout: the style of the host view around the native one.
  const slotHeight = tree => {
    const style = [].concat(tree.toJSON().props.style).filter(Boolean);
    return Object.assign({}, ...style).height;
  };
  const reportHeight = async (tree, height) => {
    await ReactTestRenderer.act(() => {
      nativeSlot(tree).props.onHeightChange({nativeEvent: {height}});
    });
  };

  it('renders the native slot view for the slot id at zero height', async () => {
    const {PushwooshInlineSlot} = loadInline(makeNative());

    const tree = await render(<PushwooshInlineSlot slotId="home_top" testID="slot" />);

    expect(nativeSlot(tree).props.slotId).toBe('home_top');
    expect(slotHeight(tree)).toBe(0);
  });

  it('grows to the height the native view reports over the animation', async () => {
    jest.useFakeTimers();
    const {PushwooshInlineSlot} = loadInline(makeNative());
    const tree = await render(<PushwooshInlineSlot slotId="home_top" />);

    await reportHeight(tree, 120);
    await ReactTestRenderer.act(() => {
      jest.advanceTimersByTime(100);
    });
    const midway = slotHeight(tree);
    await ReactTestRenderer.act(() => {
      jest.advanceTimersByTime(1000);
    });

    expect(midway).toBeGreaterThan(0);
    expect(midway).toBeLessThan(120);
    expect(slotHeight(tree)).toBe(120);
  });

  it('jumps to the height without an animation when the user reduces motion', async () => {
    jest.spyOn(AccessibilityInfo, 'isReduceMotionEnabled').mockResolvedValue(true);
    const {PushwooshInlineSlot} = loadInline(makeNative());
    const tree = await render(<PushwooshInlineSlot slotId="home_top" />);

    await reportHeight(tree, 80);

    expect(slotHeight(tree)).toBe(80);
  });
});
