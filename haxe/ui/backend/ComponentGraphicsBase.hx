package haxe.ui.backend;

import haxe.io.Bytes;
import haxe.ui.core.Component;
import haxe.ui.graphics.DrawCommand;
import haxe.ui.graphics.GradientType;
import haxe.ui.util.Color;
import haxe.ui.util.Variant;

// base graphics class, does nothing except cache draw commands - some backends dont need (or want) caching, which which case the impl will simply not call super
class ComponentGraphicsBase {
    private var _component:Component;
    private var _drawCommands:Array<DrawCommand> = [];
    private var _composing:Bool = false;
    
    public function new(component:Component) {
        _component = component;
    }
    
    public function clear() {
        _drawCommands = [];
        addDrawCommand(Clear);
    }
    
    public function setPixel(x:Float, y:Float, color:Color) {
        addDrawCommand(SetPixel(x, y, color));
    }
    
    public function setPixels(pixels:Bytes) {
        addDrawCommand(SetPixels(pixels));
    }
    
    public function moveTo(x:Float, y:Float) {
        addDrawCommand(MoveTo(x, y));
    }
    
    public function lineTo(x:Float, y:Float) {
        addDrawCommand(LineTo(x, y));
    }
    
    public function strokeStyle( color:Null<Color>, thickness:Null<Float> = 1, alpha:Null<Float> = 1) {
        addDrawCommand(StrokeStyle(color, thickness, alpha));
    }
    
    public function circle(x:Float, y:Float, radius:Float) {
        addDrawCommand(Circle(x, y, radius));
    }
    
    public function fillStyle(color:Null<Color>, alpha:Null<Float> = 1) {
        addDrawCommand(FillStyle(color, alpha));
    }
    
    public function curveTo(controlX:Float, controlY:Float, anchorX:Float, anchorY:Float) {
        addDrawCommand(CurveTo(controlX, controlY, anchorX, anchorY));
    }
    
    public function cubicCurveTo(controlX1:Float, controlY1:Float, controlX2:Float, controlY2:Float, anchorX:Float, anchorY:Float) {
        addDrawCommand(CubicCurveTo(controlX1, controlY1, controlX2, controlY2, anchorX, anchorY));
    }
    
    public function rectangle(x:Float, y:Float, width:Float, height:Float) {
        addDrawCommand(Rectangle(x, y, width, height));
    }
    
    public function image(resource:Variant, x:Null<Float> = null, y:Null<Float> = null, width:Null<Float> = null, height:Null<Float> = null) {
        addDrawCommand(Image(resource, x, y, width, height));
    }

    public function beginPath() {
        addDrawCommand(BeginPath);
    }

    public function closePath() {
        addDrawCommand(ClosePath);
    }
    
    public function ellipse(x:Float, y:Float, width:Float, height:Float) {
        addDrawCommand(Ellipse(x, y, width, height));
        if (!hasNativeShapes()) {
            compose(function() {
                var k = 0.5522848;
                var rx = width / 2;
                var ry = height / 2;
                var cx = x + rx;
                var cy = y + ry;
                beginPath();
                moveTo(cx + rx, cy);
                cubicCurveTo(cx + rx, cy + ry * k, cx + rx * k, cy + ry, cx, cy + ry);
                cubicCurveTo(cx - rx * k, cy + ry, cx - rx, cy + ry * k, cx - rx, cy);
                cubicCurveTo(cx - rx, cy - ry * k, cx - rx * k, cy - ry, cx, cy - ry);
                cubicCurveTo(cx + rx * k, cy - ry, cx + rx, cy - ry * k, cx + rx, cy);
                closePath();
            });
        }
    }

    public function roundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float) {
        addDrawCommand(RoundedRectangle(x, y, width, height, radius));
        if (!hasNativeShapes()) {
            compose(function() {
                var r = Math.max(0, Math.min(radius, Math.min(width, height) / 2));
                beginPath();
                moveTo(x + r, y);
                lineTo(x + width - r, y);
                curveTo(x + width, y, x + width, y + r);
                lineTo(x + width, y + height - r);
                curveTo(x + width, y + height, x + width - r, y + height);
                lineTo(x + r, y + height);
                curveTo(x, y + height, x, y + height - r);
                lineTo(x, y + r);
                curveTo(x, y, x + r, y);
                closePath();
            });
        }
    }

    public function polygon(points:Array<Float>) {
        addDrawCommand(Polygon(points.copy()));
        if (!hasNativeShapes() && points.length >= 4) {
            compose(function() {
                beginPath();
                moveTo(points[0], points[1]);
                var i = 2;
                while (i + 1 < points.length) {
                    lineTo(points[i], points[i + 1]);
                    i += 2;
                }
                lineTo(points[0], points[1]);
                closePath();
            });
        }
    }

    public function arc(x:Float, y:Float, radius:Float, startAngle:Float, endAngle:Float) {
        addDrawCommand(Arc(x, y, radius, startAngle, endAngle));
        if (!hasNativeShapes()) {
            compose(function() {
                var points = arcPoints(x, y, radius, startAngle, endAngle);
                moveTo(points[0], points[1]);
                var i = 2;
                while (i + 1 < points.length) {
                    lineTo(points[i], points[i + 1]);
                    i += 2;
                }
            });
        }
    }

    public function gradientStyle(type:GradientType, colors:Array<Color>, alphas:Array<Float> = null, ratios:Array<Float> = null, angle:Float = 0) {
        if (alphas == null) {
            alphas = [for (_ in colors) 1.0];
        }
        if (ratios == null) {
            ratios = [for (i in 0...colors.length) colors.length > 1 ? i / (colors.length - 1) : 0];
        }
        addDrawCommand(GradientStyle(type, colors.copy(), alphas.copy(), ratios.copy(), angle));
        if (!hasNativeShapes() && colors.length > 0) {
            compose(function() {
                fillStyle(colors[0], alphas[0]);
            });
        }
    }

    public function text(text:String, x:Float, y:Float, color:Color = 0x000000, size:Float = 13) {
        addDrawCommand(Text(text, x, y, color, size));
    }

    private function hasNativeShapes():Bool {
        return false;
    }

    private function compose(fn:Void->Void) {
        var original = _composing;
        _composing = true;
        fn();
        _composing = original;
    }

    private function arcPoints(x:Float, y:Float, radius:Float, startAngle:Float, endAngle:Float):Array<Float> {
        var start = startAngle * Math.PI / 180;
        var end = endAngle * Math.PI / 180;
        var span = end - start;
        var segments = Std.int(Math.max(2, Math.min(256, Math.ceil(Math.abs(span) * Math.max(radius, 1) / 6))));
        var points:Array<Float> = [];
        for (i in 0...segments + 1) {
            var angle = start + span * i / segments;
            points.push(x + Math.cos(angle) * radius);
            points.push(y + Math.sin(angle) * radius);
        }
        return points;
    }

    private function addDrawCommand(command:DrawCommand) {
        if (_composing) {
            return;
        }
        _drawCommands.push(command);
    }

    public function resize(width:Null<Float>, height:Null<Float>) {
    }
    
    public function setProperty(name:String, value:String) {
    }

    private function detach() {
    }
    
    private function replayDrawCommands() {
        var commands = _drawCommands.copy();
        _drawCommands = [];
        for (c in commands) {
            switch (c) {
                case Clear:
                    clear();
                case SetPixel(x, y, color):    
                    setPixel(x, y, color);
                case SetPixels(pixels):    
                    setPixels(pixels);
                case MoveTo(x, y): 
                    moveTo(x, y);
                case LineTo(x, y):
                    lineTo(x, y);
                case StrokeStyle(color, thickness, alpha):
                    strokeStyle(color, thickness, alpha);
                case Circle(x, y, radius):
                    circle(x, y, radius);
                case FillStyle(color, alpha):
                    fillStyle(color, alpha);
                case CurveTo(controlX, controlY, anchorX, anchorY):
                    curveTo(controlX, controlY, anchorX, anchorY);
                case CubicCurveTo(controlX1, controlY1, controlX2, controlY2, anchorX, anchorY):
                    cubicCurveTo(controlX1, controlY1, controlX2, controlY2, anchorX, anchorY);
                case Rectangle(x, y, width, height):
                    rectangle(x, y, width, height);
                case Image(resource, x, y, width, height):
                    image(resource, x, y, width, height);
                case BeginPath:
                    beginPath();
                case ClosePath:
                    closePath();
                case Ellipse(x, y, width, height):
                    ellipse(x, y, width, height);
                case RoundedRectangle(x, y, width, height, radius):
                    roundedRectangle(x, y, width, height, radius);
                case Polygon(points):
                    polygon(points);
                case Arc(x, y, radius, startAngle, endAngle):
                    arc(x, y, radius, startAngle, endAngle);
                case GradientStyle(type, colors, alphas, ratios, angle):
                    gradientStyle(type, colors, alphas, ratios, angle);
                case Text(text, x, y, color, size):
                    this.text(text, x, y, color, size);
            }
        }
    }
}