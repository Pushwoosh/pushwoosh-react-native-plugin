package com.pushwoosh.reactnativeplugin;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.facebook.react.bridge.Arguments;
import com.facebook.react.bridge.ReactContext;
import com.facebook.react.bridge.WritableMap;
import com.facebook.react.uimanager.SimpleViewManager;
import com.facebook.react.uimanager.ThemedReactContext;
import com.facebook.react.uimanager.UIManagerHelper;
import com.facebook.react.uimanager.annotations.ReactProp;
import com.facebook.react.uimanager.events.Event;
import com.facebook.react.uimanager.events.EventDispatcher;

import java.util.Collections;
import java.util.HashMap;
import java.util.Map;

/**
 * Native side of the JS PushwooshInlineSlot, a legacy view manager: one class for both architectures, the
 * New Architecture runs it through its interop layer. Reports the height the slot's banner needs, which
 * the JS component animates to.
 */
public class InlineSlotViewManager extends SimpleViewManager<InlineSlotContainer> {
	// Not named after an SDK class, as on iOS, where React Native resolves components by class name too.
	static final String NAME = "PushwooshInlineSlotView";
	private static final String HEIGHT_CHANGE_EVENT = "topHeightChange";

	@NonNull
	@Override
	public String getName() {
		return NAME;
	}

	@NonNull
	@Override
	protected InlineSlotContainer createViewInstance(@NonNull ThemedReactContext reactContext) {
		InlineSlotContainer container = new InlineSlotContainer(reactContext);
		container.setOnHeightChangeListener(heightDp -> {
			EventDispatcher dispatcher = UIManagerHelper.getEventDispatcherForReactTag((ReactContext) container.getContext(), container.getId());
			if (dispatcher != null) {
				dispatcher.dispatchEvent(new HeightChangeEvent(UIManagerHelper.getSurfaceId(container), container.getId(), heightDp));
			}
		});
		return container;
	}

	@ReactProp(name = "slotId")
	public void setSlotId(InlineSlotContainer view, @Nullable String slotId) {
		view.getSlotView().setSlotId(slotId == null ? "" : slotId);
	}

	@Override
	public void onDropViewInstance(@NonNull InlineSlotContainer view) {
		view.setOnHeightChangeListener(null);
		super.onDropViewInstance(view);
	}

	@Nullable
	@Override
	public Map<String, Object> getExportedCustomDirectEventTypeConstants() {
		Map<String, Object> base = super.getExportedCustomDirectEventTypeConstants();
		Map<String, Object> constants = base == null ? new HashMap<>() : new HashMap<>(base);
		constants.put(HEIGHT_CHANGE_EVENT, Collections.singletonMap("registrationName", "onHeightChange"));
		return constants;
	}

	private static final class HeightChangeEvent extends Event<HeightChangeEvent> {
		private final float heightDp;

		HeightChangeEvent(int surfaceId, int viewId, float heightDp) {
			super(surfaceId, viewId);
			this.heightDp = heightDp;
		}

		@NonNull
		@Override
		public String getEventName() {
			return HEIGHT_CHANGE_EVENT;
		}

		@Override
		protected WritableMap getEventData() {
			WritableMap data = Arguments.createMap();
			data.putDouble("height", heightDp);
			return data;
		}
	}
}
