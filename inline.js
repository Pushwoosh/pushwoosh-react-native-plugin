'use strict';

/**
 * Inline banners: slots placed in the app's own screens that show banners chosen in the Control Panel.
 *
 * Put a PushwooshInlineSlot with a slot id on screen and the native SDK requests, draws and reports its
 * banner by itself. Apps that draw banners themselves use PushwooshInline: request slots, read a banner
 * as data and report its show, clicks and dismissal.
 *
 * ```javascript
 * import {PushwooshInlineSlot, PushwooshInline} from 'pushwoosh-react-native-plugin/inline';
 * ```
 *
 * iOS needs the PushwooshInApp module (the Swift package with `in_app: true`), Android needs nothing.
 */

import {createElement, useCallback, useEffect, useRef} from 'react';
import {AccessibilityInfo, Animated, DeviceEventEmitter, Easing, StyleSheet, requireNativeComponent} from 'react-native';
import NativePushwoosh from './src/specs/NativePushwoosh';

const SLOT_UPDATED_EVENT = 'inlineSlotUpdated';
const SLOT_SHOWN_EVENT = 'inlineSlotShown';
const SLOT_CLICKED_EVENT = 'inlineSlotClicked';
const SLOT_DISMISSED_EVENT = 'inlineSlotDismissed';

/**
 * Why an inline request failed. The same codes on iOS and Android, see the constants below. The native
 * codes map one to one: iOS errors of the `com.pushwoosh.inline` domain are 1-5, any other iOS error
 * (transport) is 0 with the domain and code at the start of the message, and a missing PushwooshInApp
 * module is 0 with a message that names it; Android PushwooshInlineException codes are 0-5.
 */
export class PushwooshInlineError extends Error {
	constructor(code, message) {
		super(message);
		this.name = 'PushwooshInlineError';
		this.code = code;
	}
}

// A transport failure (no network, a server or HTTP error), or on iOS the inline module missing.
PushwooshInlineError.OTHER = 0;
// No slot ids left after dropping empty ones and duplicates, or more than 10 slots in one request.
PushwooshInlineError.INVALID_ARGUMENT = 1;
// No inline banners endpoint can be resolved (a reverse proxy without the device API path).
PushwooshInlineError.ENDPOINT_UNAVAILABLE = 2;
// Manual requests are limited to 5 per session, then one per 3 minutes; the slots keep their banners.
PushwooshInlineError.RATE_LIMITED = 3;
// The server answered without a `slots` object.
PushwooshInlineError.INVALID_RESPONSE = 4;
// A user change is not confirmed by the server yet, or the user or the app changed during the request.
PushwooshInlineError.OWNER_CHANGED = 5;

function toError(error) {
	const code = Number(error && error.code);
	const message = error && error.message ? error.message : String(error);
	return new PushwooshInlineError(Number.isInteger(code) && code >= 0 && code <= 5 ? code : 0, message);
}

// iOS and Android send the same shape; expireDate comes in seconds since 1970.
function toBanner(value) {
	if (!value || typeof value !== 'object') {
		return null;
	}
	const payload = {};
	if (value.payload && typeof value.payload === 'object') {
		Object.keys(value.payload).forEach(key => {
			if (typeof value.payload[key] === 'string') {
				payload[key] = value.payload[key];
			}
		});
	}
	return {
		slotId: String(value.slotId),
		bannerId: String(value.bannerId),
		version: typeof value.version === 'number' ? value.version : 0,
		format: typeof value.format === 'string' ? value.format : '',
		html: typeof value.html === 'string' ? value.html : null,
		payload,
		expireDate: typeof value.expireDate === 'number' ? new Date(value.expireDate * 1000) : null,
		isTest: value.isTest === true,
	};
}

function subscribe(eventName, listener) {
	return DeviceEventEmitter.addListener(eventName, event =>
		listener({
			slotId: event.slotId,
			banner: toBanner(event.banner),
			elementId: typeof event.elementId === 'string' ? event.elementId : null,
		}),
	);
}

/**
 * Inline banners as data, for apps that draw banners themselves, and the events of every slot.
 *
 * Slots shown by PushwooshInlineSlot are requested, drawn and reported by the native SDK; nothing here
 * is needed for them. The request limits and the show rules are the native SDK's.
 */
export const PushwooshInline = {
	/**
	 * Requests the banners of up to 10 slots now. Resolves once the server answered; a slot the server
	 * leaves empty collapses. Rejects with PushwooshInlineError, and the slots keep what they showed.
	 * Manual requests are limited to 5 per session, then one per 3 minutes: slots on screen in a
	 * PushwooshInlineSlot are requested without this call.
	 */
	requestSlots(slotIds) {
		return NativePushwoosh.requestInlineSlots(slotIds).catch(error => {
			throw toError(error);
		});
	},

	/**
	 * The banner the slot holds now, null when the slot is empty. Reading a banner does not count as
	 * showing it: call trackShown once the app put it on screen.
	 */
	banner(slotId) {
		return NativePushwoosh.getInlineBanner(slotId).then(toBanner);
	},

	/** Reports that the app showed the banner itself; counted once per banner version. */
	trackShown(slotId, bannerId) {
		return NativePushwoosh.trackInlineShown(slotId, bannerId);
	},

	/** Reports a tap on the banner drawn by the app; elementId = the tapped element, none = the banner itself. */
	trackClick(slotId, bannerId, elementId) {
		return NativePushwoosh.trackInlineClick(slotId, bannerId, elementId == null ? null : elementId);
	},

	/**
	 * Closes the banner: the slot becomes empty at once, the banner does not come back before its
	 * expire date, and the slot later gets its next banner.
	 */
	dismiss(slotId, bannerId) {
		return NativePushwoosh.dismissInlineBanner(slotId, bannerId);
	},

	/**
	 * Theme banners are drawn in, one for every slot: 'app' (default) follows the theme of the app's
	 * window, which Appearance.setColorScheme sets; 'system' follows the device setting; 'light' and
	 * 'dark' are fixed.
	 */
	setColorScheme(colorScheme) {
		return NativePushwoosh.setInlineColorScheme(colorScheme);
	},

	/** The theme banners are drawn in: 'app', 'system', 'light' or 'dark'. */
	getColorScheme() {
		return NativePushwoosh.getInlineColorScheme();
	},

	/**
	 * A slot got a new banner, or a slot that had one became empty (banner is null). Only changes count,
	 * as in the native SDKs: a slot that was empty and stays empty after the server's answer gets no event.
	 * Returns the subscription; call remove() on it to stop listening.
	 */
	onSlotUpdated(listener) {
		return subscribe(SLOT_UPDATED_EVENT, listener);
	},

	/** A banner was shown: half of it stayed on screen for 0.3 s, or the app called trackShown. Once per banner version. */
	onSlotShown(listener) {
		return subscribe(SLOT_SHOWN_EVENT, listener);
	},

	/** A banner was tapped; elementId = the native element or the HTML element's data-pw-id, null = the banner itself. */
	onSlotClicked(listener) {
		return subscribe(SLOT_CLICKED_EVENT, listener);
	},

	/** A banner was closed (its close button, a close action or dismiss) and its slot collapsed. */
	onSlotDismissed(listener) {
		return subscribe(SLOT_DISMISSED_EVENT, listener);
	},
};

const ANIMATION_MS = 500;

let NativeInlineSlot = null;

// Registered on first use, so an app without slots never asks for the native component.
function nativeInlineSlot() {
	if (!NativeInlineSlot) {
		NativeInlineSlot = requireNativeComponent('PushwooshInlineSlotView');
	}
	return NativeInlineSlot;
}

/**
 * An inline banner slot. Zero height while the slot has no banner; when one arrives the slot grows to the
 * banner's height with an animation, so the content below moves aside, and collapses again when the slot
 * becomes empty or the banner is closed. The native SDK requests the slot when it first appears on screen,
 * draws the banner and counts it as shown once at least half of it stays on screen for 0.3 s; taps and the
 * close button are reported too.
 *
 * Props: slotId (required), plus View props for the slot's place in the layout (style without height, testID).
 */
export function PushwooshInlineSlot(props) {
	const {slotId, style, ...viewProps} = props;
	const height = useRef(null);
	if (height.current === null) {
		height.current = new Animated.Value(0);
	}
	const reduceMotion = useRef(false);

	useEffect(() => {
		let mounted = true;
		AccessibilityInfo.isReduceMotionEnabled().then(enabled => {
			if (mounted) {
				reduceMotion.current = enabled;
			}
		});
		const subscription = AccessibilityInfo.addEventListener('reduceMotionChanged', enabled => {
			reduceMotion.current = enabled;
		});
		return () => {
			mounted = false;
			subscription.remove();
		};
	}, []);

	const onHeightChange = useCallback(event => {
		Animated.timing(height.current, {
			toValue: event.nativeEvent.height,
			duration: reduceMotion.current ? 0 : ANIMATION_MS,
			easing: Easing.out(Easing.cubic),
			useNativeDriver: false,
		}).start();
	}, []);

	return createElement(
		Animated.View,
		{...viewProps, style: [style, {height: height.current}]},
		createElement(nativeInlineSlot(), {slotId, onHeightChange, style: styles.fill}),
	);
}

const styles = StyleSheet.create({
	fill: {flex: 1},
});
