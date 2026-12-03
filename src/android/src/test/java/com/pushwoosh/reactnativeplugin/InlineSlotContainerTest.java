package com.pushwoosh.reactnativeplugin;

import static android.view.ViewGroup.LayoutParams.MATCH_PARENT;
import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.app.Activity;
import android.content.Context;
import android.graphics.Point;
import android.graphics.Rect;
import android.os.Looper;
import android.view.View;
import android.widget.FrameLayout;

import com.facebook.react.uimanager.ReactOverflowView;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.annotation.Config;

/**
 * The slot as the SDK and the JS component see it: whether the SDK finds a 0-high slot (empty, or holding a
 * control-group banner) on screen, which it checks by the slot's top edge in the visible part of the slot's parent,
 * and the height the component takes when React Native detaches the slot and attaches it again.
 */
@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class InlineSlotContainerTest {

    private static final int VIEWPORT_HEIGHT = 100;

    private Activity activity;
    private FrameLayout scrolled;

    // A screen with a scroll view: its viewport clips (overflow hidden) the content scrolled in it.
    @Before
    public void setUp() {
        activity = Robolectric.buildActivity(Activity.class).setup().get();
        FrameLayout screen = new ReactLikeView(activity, null);
        FrameLayout viewport = new ReactLikeView(activity, "hidden");
        scrolled = new ReactLikeView(activity, null);
        viewport.addView(scrolled, new FrameLayout.LayoutParams(MATCH_PARENT, 1000));
        screen.addView(viewport, new FrameLayout.LayoutParams(MATCH_PARENT, VIEWPORT_HEIGHT));
        activity.setContentView(screen);
    }

    // Verifies that the SDK finds a 0-high slot inside the visible part of a scroll view on screen, so a
    // control-group banner in it is counted. The slot's parent used to be 0 high too and never visible.
    @Test
    public void testZeroHighSlotIsOnScreenWhenInsideTheViewport() {
        InlineSlotContainer container = slotAt(VIEWPORT_HEIGHT / 2);

        assertEquals(0, container.getSlotView().getHeight());
        assertTrue(sdkFindsSlotOnScreen(container));
    }

    // Verifies that a 0-high slot scrolled below the viewport stays off screen for the SDK, although it is
    // still inside the window and React Native views do not clip their children.
    @Test
    public void testZeroHighSlotIsOffScreenWhenBelowTheViewport() {
        InlineSlotContainer container = slotAt(VIEWPORT_HEIGHT + 50);

        assertFalse(sdkFindsSlotOnScreen(container));
    }

    // Verifies that a slot whose banner went away while React Native had it detached (a list that clips its rows
    // scrolled it away, then the banner expired) collapses when attached again at the same width. The SDK drops
    // the banner on detach and reports no height for the empty slot, so the component kept the banner's height.
    @Test
    public void testSlotCollapsesWhenAttachedAgainEmpty() {
        InlineSlotContainer container = slotAt(0);
        List<Float> heights = heightsPassedOn(container);
        View banner = sdkDrawsBanner(container, 120f);

        scrolled.removeView(container);
        container.getSlotView().removeView(banner);
        scrolled.addView(container);
        idle();

        assertEquals(Arrays.asList(120f, 0f), heights);
    }

    // Verifies that a slot attached again with its banner, which the SDK draws anew without reporting the same
    // height again, keeps the banner's height.
    @Test
    public void testSlotKeepsItsHeightWhenAttachedAgainWithItsBanner() {
        InlineSlotContainer container = slotAt(0);
        List<Float> heights = heightsPassedOn(container);
        sdkDrawsBanner(container, 120f);

        scrolled.removeView(container);
        scrolled.addView(container);
        idle();

        assertEquals(Collections.singletonList(120f), heights);
    }

    // Verifies that a banner as high as the one before expands a slot that collapsed on attach: the SDK reports no
    // height for it, as the height it reported last is the same.
    @Test
    public void testSlotExpandsForABannerAsHighAsTheLastAfterCollapsingOnAttach() {
        InlineSlotContainer container = slotAt(0);
        List<Float> heights = heightsPassedOn(container);
        View banner = sdkDrawsBanner(container, 120f);
        scrolled.removeView(container);
        container.getSlotView().removeView(banner);
        scrolled.addView(container);
        idle();

        container.getSlotView().addView(new View(activity));
        idle();

        assertEquals(Arrays.asList(120f, 0f, 120f), heights);
    }

    private InlineSlotContainer slotAt(int top) {
        InlineSlotContainer container = new InlineSlotContainer(activity);
        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(MATCH_PARENT, 0);
        params.topMargin = top;
        scrolled.addView(container, params);
        idle();
        container.onPreDraw();
        return container;
    }

    private static List<Float> heightsPassedOn(InlineSlotContainer container) {
        List<Float> heights = new ArrayList<>();
        container.setOnHeightChangeListener(heights::add);
        return heights;
    }

    /** The SDK draws a banner in the slot view and reports the height it needs. */
    private View sdkDrawsBanner(InlineSlotContainer container, float heightDp) {
        View banner = new View(activity);
        container.getSlotView().addView(banner);
        container.onNativeHeightChanged(heightDp);
        idle();
        return banner;
    }

    private static void idle() {
        shadowOf(Looper.getMainLooper()).idle();
    }

    /**
     * The SDK's check for a control-group slot, as PushwooshInlineView.isLineVisible runs it in 6.17.4; the AAR is
     * obfuscated, so it cannot be called by name.
     */
    private static boolean sdkFindsSlotOnScreen(InlineSlotContainer container) {
        View slot = container.getSlotView();
        Rect visible = new Rect();
        Point offset = new Point();
        if (!((View) slot.getParent()).getGlobalVisibleRect(visible, offset)) {
            return false;
        }
        int lineY = offset.y + slot.getTop();
        return lineY >= visible.top && lineY < visible.bottom;
    }

    /** Like a React Native view: clipChildren off, clipping comes from the overflow prop. */
    private static final class ReactLikeView extends FrameLayout implements ReactOverflowView {
        private final String overflow;

        ReactLikeView(Context context, String overflow) {
            super(context);
            this.overflow = overflow;
            setClipChildren(false);
        }

        @Override
        public String getOverflow() {
            return overflow;
        }
    }
}
