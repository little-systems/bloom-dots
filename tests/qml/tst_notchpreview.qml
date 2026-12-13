import QtQuick
import QtTest
import "../../shell/modules/notch"
import "../../shell/common/render"

Item {
	id: host
	width: 1000; height: 480
	Item { id: first; x: 320; y: 40; width: 30; height: 30 }
	Item { id: second; x: 650; y: 40; width: 30; height: 30 }
	StatusTooltip { id: tip; text: "Preview"; pillLeft: 300; pillRight: 700 }
	TestCase {
		name: "NotchPreview"
		when: windowShown
		function init() {
			tip.hideNow();
			tryCompare(tip, "opacity", 0, 500);
			Render.reduceMotion = false;
			tip.expanded = false;
		}
		function cleanup() { Render.reduceMotion = false; }
		function test_leavingBeforeTheDelayCancels() {
			tip.showFor(first);
			verify(!tip.shown);
			tip.hideNow();
			wait(450);
			verify(!tip.shown);
		}
		function test_movingBetweenItemsDoesNotFlash() {
			tip.showFor(first);
			tryCompare(tip, "opacity", 1, 1000);
			tip.hideNow();
			tip.showFor(second);
			verify(tip.shown, "handoff stays visible instead of flashing off for another delay");
			compare(tip._anchor, second);
		}
		function test_expandedPreviewsStayOutsideThePanel() {
			tip.expanded = true;
			tip.showFor(first);
			tryCompare(tip, "shown", true, 1000);
			compare(tip.x + tip.width, 290);
			tip.showFor(second);
			compare(tip.x, 710);
			verify(tip.x + tip.width <= host.width);
		}
		function test_hiddenPreviewKeepsItsPosition() {
			tip.showFor(second);
			tryCompare(tip, "opacity", 1, 1000);
			const x = tip.x;
			tip.hideNow();
			compare(tip.x, x, "fading out must not jump to the edge");
		}
		function test_reduceMotionSkipsTheFade() {
			Render.reduceMotion = true;
			tip.showFor(first);
			tryCompare(tip, "shown", true, 1000);
			compare(tip.opacity, 1);
			tip.hideNow();
			compare(tip.opacity, 0);
		}
	}
}
