package haxe.ui.components;

import haxe.ui.core.Screen;
import haxe.ui.events.MouseEvent;
import haxe.ui.events.UIEvent;
import haxe.ui.graphics.ComponentGraphics;
import haxe.ui.styles.Style;
import haxe.ui.util.Color;
import haxe.ui.util.CubicBezier;
import haxe.ui.util.MathUtil;

class CurveEditor extends Canvas {
    @:clonable public var overshoot(default, set):Float = 0.5;
    private function set_overshoot(value:Float):Float {
        overshoot = Math.max(0, value);
        redraw();
        return value;
    }

    @:clonable public var snap:Float = 0;

    @:clonable public var handleRadius:Float = 6;

    @:clonable public var curveThickness:Float = 2;

    private var _bezier:CubicBezier = CubicBezier.preset("ease");
    private var _dragging:Int = 0;
    private var _shown:Float = 0.5;
    private var _lineColor:Color = 0x407dbf;
    private var _gridColor:Color = 0xd2d2d2;
    private var _preview:Null<Float> = null;

    public function new() {
        super();
        registerEvent(MouseEvent.MOUSE_DOWN, onCurveMouseDown);
    }

    @:clonable public var curve(get, set):String;
    private function get_curve():String {
        return _bezier.toString();
    }
    private function set_curve(value:String):String {
        var next = CubicBezier.parse(value);
        if (next != null) {
            change(next);
        }
        return value;
    }

    private override function get_value():Dynamic {
        return curve;
    }
    private override function set_value(value:Dynamic):Dynamic {
        curve = value == null ? null : Std.string(value);
        return value;
    }

    public var bezier(get, never):CubicBezier;
    private function get_bezier():CubicBezier {
        return _bezier;
    }

    public var previewTime(get, set):Null<Float>;
    private function get_previewTime():Null<Float> {
        return _preview;
    }
    private function set_previewTime(value:Null<Float>):Null<Float> {
        if (_preview != value) {
            _preview = value;
            redraw();
        }
        return value;
    }

    private function change(next:CubicBezier) {
        var previous = curve;
        _bezier = next;
        if (previous == curve) {
            return;
        }
        redraw();
        var event = new UIEvent(UIEvent.CHANGE);
        event.previousValue = previous;
        event.value = curve;
        dispatch(event);
    }

    private override function applyStyle(style:Style) {
        super.applyStyle(style);
        var line:Color = style.color == null ? _lineColor : style.color;
        var grid:Color = style.borderColor == null ? _gridColor : style.borderColor;
        if (line != _lineColor || grid != _gridColor) {
            _lineColor = line;
            _gridColor = grid;
            redraw();
        }
    }

    private override function validateComponentLayout():Bool {
        var b = super.validateComponentLayout();
        redraw();
        return b;
    }

    private inline function areaLeft():Float return handleRadius + 1;

    private inline function areaWidth():Float return Math.max(1, width - areaLeft() * 2);

    private inline function areaHeight():Float return Math.max(1, (height - areaLeft() * 2) / (1 + _shown * 2));

    private inline function areaBottom():Float return areaLeft() + areaHeight() * (1 + _shown);

    private inline function toX(x:Float):Float return areaLeft() + x * areaWidth();

    private inline function toY(y:Float):Float return areaBottom() - y * areaHeight();

    private function redraw() {
        var w:Null<Float> = width;
        var h:Null<Float> = height;
        if (w == null || w <= 0 || h == null || h <= 0 || componentGraphics == null) {
            return;
        }
        if (_dragging == 0) {
            _shown = overshoot;
            for (y in [_bezier.y1, _bezier.y2]) {
                _shown = Math.max(_shown, Math.max(y - 1, -y));
            }
        }
        var g:ComponentGraphics = componentGraphics;
        g.clear();
        g.strokeStyle(_gridColor, 1);
        g.fillStyle(null);
        g.moveTo(toX(0), toY(0));
        g.lineTo(toX(1), toY(0));
        g.moveTo(toX(0), toY(1));
        g.lineTo(toX(1), toY(1));
        g.moveTo(toX(0), toY(0));
        g.lineTo(toX(_bezier.x1), toY(_bezier.y1));
        g.moveTo(toX(1), toY(1));
        g.lineTo(toX(_bezier.x2), toY(_bezier.y2));

        g.strokeStyle(_lineColor, curveThickness);
        g.moveTo(toX(0), toY(0));
        g.cubicCurveTo(toX(_bezier.x1), toY(_bezier.y1), toX(_bezier.x2), toY(_bezier.y2), toX(1), toY(1));

        g.strokeStyle(_lineColor, 1);
        g.fillStyle(_lineColor);
        g.circle(toX(_bezier.x1), toY(_bezier.y1), handleRadius);
        g.circle(toX(_bezier.x2), toY(_bezier.y2), handleRadius);
        if (_preview != null) {
            g.circle(toX(MathUtil.clamp(_preview, 0, 1)), toY(_bezier.evaluate(_preview)), handleRadius * 0.7);
        }
    }

    private function onCurveMouseDown(event:MouseEvent) {
        if (disabled) {
            return;
        }
        event.cancel();
        var x = event.screenX - screenLeft;
        var y = event.screenY - screenTop;
        _dragging = distance(x, y, _bezier.x1, _bezier.y1) <= distance(x, y, _bezier.x2, _bezier.y2) ? 1 : 2;
        Screen.instance.registerEvent(MouseEvent.MOUSE_MOVE, onCurveMouseMove);
        Screen.instance.registerEvent(MouseEvent.MOUSE_UP, onCurveMouseUp);
        dragPoint(x, y);
    }

    private function distance(x:Float, y:Float, pointX:Float, pointY:Float):Float {
        var dx = x - toX(pointX);
        var dy = y - toY(pointY);
        return dx * dx + dy * dy;
    }

    private function onCurveMouseMove(event:MouseEvent) {
        dragPoint(event.screenX - screenLeft, event.screenY - screenTop);
    }

    private function onCurveMouseUp(_) {
        stopDragging();
    }

    private function stopDragging() {
        var wasDragging = _dragging != 0;
        _dragging = 0;
        if (wasDragging && _isDisposed == false) {
            redraw();
        }
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_MOVE, onCurveMouseMove);
        Screen.instance.unregisterEvent(MouseEvent.MOUSE_UP, onCurveMouseUp);
    }

    private function dragPoint(x:Float, y:Float) {
        if (_dragging == 0) {
            return;
        }
        var pointX = MathUtil.clamp((x - areaLeft()) / areaWidth(), 0, 1);
        var pointY = MathUtil.clamp((areaBottom() - y) / areaHeight(), -_shown, 1 + _shown);
        if (snap > 0) {
            pointX = MathUtil.clamp(Math.round(pointX / snap) * snap, 0, 1);
            pointY = Math.round(pointY / snap) * snap;
        }
        pointX = MathUtil.round(pointX, 3);
        pointY = MathUtil.round(pointY, 3);
        if (_dragging == 1) {
            change(new CubicBezier(pointX, pointY, _bezier.x2, _bezier.y2));
        } else {
            change(new CubicBezier(_bezier.x1, _bezier.y1, pointX, pointY));
        }
    }

    private override function onDestroy() {
        stopDragging();
        super.onDestroy();
    }
}
