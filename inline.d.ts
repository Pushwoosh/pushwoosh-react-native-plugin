import type {ComponentType} from 'react';
import type {EmitterSubscription, ViewProps} from 'react-native';

/** Theme inline banners are drawn in, one for every slot of the app. */
export type PushwooshInlineColorScheme = 'app' | 'system' | 'light' | 'dark';

/** A banner the server put into an inline slot, as data; the same on iOS and Android. */
export type PushwooshInlineBanner = {
  slotId: string;
  bannerId: string;
  /** Grows every time the banner content changes. */
  version: number;
  /** 'native' or 'html'. */
  format: string;
  /** The HTML document of an 'html' banner, null for other formats. */
  html: string | null;
  /** Campaign data set in the Control Panel; only string values are kept. */
  payload: Record<string, string>;
  /** The banner is not shown from this moment on; null = never expires. */
  expireDate: Date | null;
  /** A draft sent to a test device; its events are not counted in campaign statistics. */
  isTest: boolean;
};

/** What happened to an inline slot. */
export type PushwooshInlineEvent = {
  slotId: string;
  /** The slot's banner; null only in onSlotUpdated when the slot became empty. */
  banner: PushwooshInlineBanner | null;
  /** The tapped element in onSlotClicked (a native element id or the HTML element's data-pw-id); null = the banner itself. */
  elementId: string | null;
};

/** Why an inline request failed; code is one of the constants, the same on iOS and Android. */
export class PushwooshInlineError extends Error {
  static readonly OTHER: 0;
  static readonly INVALID_ARGUMENT: 1;
  static readonly ENDPOINT_UNAVAILABLE: 2;
  static readonly RATE_LIMITED: 3;
  static readonly INVALID_RESPONSE: 4;
  static readonly OWNER_CHANGED: 5;
  readonly code: 0 | 1 | 2 | 3 | 4 | 5;
  constructor(code: number, message: string);
}

export const PushwooshInline: {
  /** Requests the banners of up to 10 slots; rejects with PushwooshInlineError. */
  requestSlots(slotIds: string[]): Promise<void>;
  /** The banner the slot holds now, null when the slot is empty. */
  banner(slotId: string): Promise<PushwooshInlineBanner | null>;
  trackShown(slotId: string, bannerId: string): Promise<void>;
  trackClick(slotId: string, bannerId: string, elementId?: string | null): Promise<void>;
  dismiss(slotId: string, bannerId: string): Promise<void>;
  setColorScheme(colorScheme: PushwooshInlineColorScheme): Promise<void>;
  getColorScheme(): Promise<PushwooshInlineColorScheme>;
  /** Only changes: a new banner, or a slot with a banner became empty; an empty slot that stays empty gets no event. */
  onSlotUpdated(listener: (event: PushwooshInlineEvent) => void): EmitterSubscription;
  onSlotShown(listener: (event: PushwooshInlineEvent) => void): EmitterSubscription;
  onSlotClicked(listener: (event: PushwooshInlineEvent) => void): EmitterSubscription;
  onSlotDismissed(listener: (event: PushwooshInlineEvent) => void): EmitterSubscription;
};

export type PushwooshInlineSlotProps = Omit<ViewProps, 'children'> & {
  /** The slot this component shows, set in the Control Panel; the same id on iOS and Android. */
  slotId: string;
};

/** An inline banner slot: zero high while empty, grows to the banner's height with an animation. */
export const PushwooshInlineSlot: ComponentType<PushwooshInlineSlotProps>;
