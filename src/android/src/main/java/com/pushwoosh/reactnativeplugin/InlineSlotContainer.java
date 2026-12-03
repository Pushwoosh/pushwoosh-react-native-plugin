package com.pushwoosh.reactnativeplugin;

import android.content.Context;
import android.content.res.Configuration;
import android.graphics.Rect;
import android.view.View;
import android.view.ViewParent;
import android.view.ViewTreeObserver;
import android.widget.FrameLayout;

import androidx.annotation.Nullable;

import com.facebook.react.uimanager.ReactOverflowView;
import com.pushwoosh.inline.PushwooshInlineView;

/**
 * The view behind the JS PushwooshInlineSlot: holds the SDK's PushwooshInlineView at the size the JS
 * component gives it and clips it to the scroll views (and overflow: hidden views) around it.
 *
 * React Native lays its views out itself and ignores requestLayout, so the container measures and lays out
 * the slot view whenever its banner changes. The SDK counts a banner as shown by getGlobalVisibleRect,
 * which clips a view to a parent only when the grandparent has clipChildren, and React Native views turn
 * clipChildren off: a slot scrolled under a header or a tab bar would count as visible. The clip bounds set
 * here are what getGlobalVisibleRect takes; the slot view sits in a second frame, so they also reach the
 * slot's parent, which the SDK checks for a control-group slot.
 *
 * The SDK reports the height a banner needs once per change, and React Native can detach the slot (a list
 * that clips its rows) while the SDK drops what it draws: the height passed on follows what the slot view
 * draws, see syncHeight().
 */
final class InlineSlotContainer extends FrameLayout implements ViewTreeObserver.OnPreDrawListener {
	private final PushwooshInlineView slotView;
	private final int[] location = new int[2];
	private final int[] parentLocation = new int[2];
	private final Rect area = new Rect();
	private final Rect parentArea = new Rect();
	private final Rect clip = new Rect();
	private boolean layoutPending;
	private int nightMode;
	@Nullable
	private PushwooshInlineView.OnHeightChangeListener heightListener;
	private float nativeHeight;
	private float reportedHeight;

	InlineSlotContainer(Context context) {
		super(context);
		slotView = new PushwooshInlineView(context);
		slotView.setOnHeightChangeListener(this::onNativeHeightChanged);
		FrameLayout frame = new SlotFrame(context);
		frame.addView(slotView, new LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT));
		addView(frame, new LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT));
	}

	PushwooshInlineView getSlotView() {
		return slotView;
	}

	/** Called on the main thread with the height in dp the JS component animates to. */
	void setOnHeightChangeListener(@Nullable PushwooshInlineView.OnHeightChangeListener listener) {
		heightListener = listener;
	}

	/** What the SDK view reports through its own height listener. */
	void onNativeHeightChanged(float heightDp) {
		nativeHeight = heightDp;
		report(heightDp);
	}

	/**
	 * Detached, the SDK view drops what it draws without reporting a height; attached again to a slot that
	 * became empty, it reports nothing, and later skips a banner as high as the height it reported last. The
	 * height passed on is therefore 0 while the slot view draws nothing, else the height it reported last.
	 */
	private void syncHeight() {
		report(slotView.getChildCount() == 0 ? 0 : nativeHeight);
	}

	private void report(float heightDp) {
		if (heightDp == reportedHeight) {
			return;
		}
		reportedHeight = heightDp;
		if (heightListener != null) {
			heightListener.onHeightChanged(heightDp);
		}
	}

	@Override
	public void requestLayout() {
		super.requestLayout();
		if (!layoutPending) {
			layoutPending = true;
			// Not a Runnable field: the FrameLayout constructor calls requestLayout before fields are initialized.
			post(this::measureAndLayout);
		}
	}

	private void measureAndLayout() {
		layoutPending = false;
		measure(MeasureSpec.makeMeasureSpec(getWidth(), MeasureSpec.EXACTLY),
				MeasureSpec.makeMeasureSpec(getHeight(), MeasureSpec.EXACTLY));
		layout(getLeft(), getTop(), getRight(), getBottom());
		syncHeight();
	}

	@Override
	protected void onAttachedToWindow() {
		super.onAttachedToWindow();
		nightMode = nightMode();
		getViewTreeObserver().addOnPreDrawListener(this);
		// The slot view attaches after its parent: check what it draws once it has.
		post(this::syncHeight);
	}

	@Override
	protected void onDetachedFromWindow() {
		getViewTreeObserver().removeOnPreDrawListener(this);
		super.onDetachedFromWindow();
	}

	/**
	 * Scrolling moves the slot without a layout: the clip follows before every frame is drawn. A night mode
	 * switch of the app's theme is passed on to the slot view here too, so the app scheme repaints it.
	 */
	@Override
	public boolean onPreDraw() {
		int mode = nightMode();
		if (mode != nightMode) {
			nightMode = mode;
			// AppCompat switches night mode in place (uiMode in configChanges): views get no onConfigurationChanged.
			slotView.dispatchConfigurationChanged(getResources().getConfiguration());
		}
		if (!visibleArea(clip)) {
			if (getClipBounds() != null) {
				setClipBounds(null);
			}
		} else if (!clip.equals(getClipBounds())) {
			setClipBounds(clip);
		}
		return true;
	}

	private int nightMode() {
		return getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
	}

	/** The part of the slot its clipping ancestors leave visible, in its own coordinates; false = all of it. */
	private boolean visibleArea(Rect out) {
		getLocationInWindow(location);
		boolean clipped = false;
		for (ViewParent parent = getParent(); parent instanceof View; parent = parent.getParent()) {
			if (!(parent instanceof ReactOverflowView)) {
				continue;
			}
			String overflow = ((ReactOverflowView) parent).getOverflow();
			if (overflow == null || "visible".equals(overflow)) {
				continue;
			}
			View view = (View) parent;
			view.getLocationInWindow(parentLocation);
			int left = parentLocation[0] - location[0];
			int top = parentLocation[1] - location[1];
			parentArea.set(left, top, left + view.getWidth(), top + view.getHeight());
			if (!clipped) {
				area.set(parentArea);
				clipped = true;
			} else if (!area.intersect(parentArea)) {
				area.setEmpty();
			}
		}
		if (!clipped || area.contains(0, 0, getWidth(), getHeight())) {
			return false;
		}
		out.set(area);
		if (!out.intersect(0, 0, getWidth(), getHeight())) {
			out.setEmpty();
		}
		return true;
	}

	/**
	 * The slot view's parent, at least 1 px high while the slot is 0 high: the SDK counts a control-group slot
	 * when the slot's top edge lies in the visible part of its parent, and a view without height is never visible.
	 */
	private static final class SlotFrame extends FrameLayout {
		SlotFrame(Context context) {
			super(context);
		}

		@Override
		protected void onMeasure(int widthMeasureSpec, int heightMeasureSpec) {
			super.onMeasure(widthMeasureSpec, heightMeasureSpec);
			setMeasuredDimension(getMeasuredWidth(), Math.max(getMeasuredHeight(), 1));
		}
	}
}
