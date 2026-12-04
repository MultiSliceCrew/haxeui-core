package haxe.ui.containers.dialogs;

import haxe.ui.components.Button;
import haxe.ui.components.Label;
import haxe.ui.containers.dialogs.Dialog.DialogButton;
import haxe.ui.containers.dialogs.Dialog.DialogEvent;
import haxe.ui.core.Screen;
import haxe.ui.events.MouseEvent;

typedef ActionSheetItem = {
    var label:String;
    @:optional var action:Void->Void;
    @:optional var destructive:Bool;
    @:optional var disabled:Bool;
    @:optional var detail:String;
}

class ActionSheet extends Dialog {
    public static var buttonHeight:Float = 56;
    public static var maxSheetWidth:Float = 560;
    public static var widthRatio:Float = 0.92;
    public static var bottomMargin:Float = 16;
    public static var destructiveStyle:String = "color: #E05555;";
    public static var current(default, null):ActionSheet = null;

    public var anchorBottom:Bool = true;
    public var cancelLabel:String = "Cancel";
    public var onCancel:Void->Void = null;
    public var selectedIndex(default, null):Int = -1;

    private var _items:Array<ActionSheetItem> = [];
    private var _list:VBox;
    private var _message:Label;
    private var _built:Bool = false;

    public function new(?title:String, ?message:String) {
        super();
        this.title = title;
        destroyOnClose = true;
        closable = true;
        buttons = null;
        _list = new VBox();
        _list.percentWidth = 100;
        if (message != null && message.length > 0) {
            _message = new Label();
            _message.percentWidth = 100;
            _message.text = message;
            addComponent(_message);
        }
        addComponent(_list);
        registerEvent(DialogEvent.DIALOG_CLOSED, function(e:DialogEvent) {
            if (current == this) {
                current = null;
            }
            if (selectedIndex < 0 && onCancel != null) {
                onCancel();
            }
        });
    }

    public var items(get, never):Array<ActionSheetItem>;
    private function get_items():Array<ActionSheetItem> {
        return _items.copy();
    }

    public function addAction(label:String, action:Void->Void = null, destructive:Bool = false, disabled:Bool = false, detail:String = null):ActionSheet {
        return addItem({label: label, action: action, destructive: destructive, disabled: disabled, detail: detail});
    }

    public function addItem(item:ActionSheetItem):ActionSheet {
        _items.push(item);
        if (_built) {
            _list.addComponent(createButton(item, _items.length - 1));
        }
        return this;
    }

    public function select(index:Int):Void {
        if (index < 0 || index >= _items.length) {
            return;
        }
        var item = _items[index];
        if (item.disabled == true) {
            return;
        }
        selectedIndex = index;
        hideDialog(DialogButton.OK);
        if (item.action != null) {
            item.action();
        }
    }

    public function cancel():Void {
        hideDialog(DialogButton.CANCEL);
    }

    public override function show() {
        if (current != null && current != this) {
            current.cancel();
        }
        current = this;
        build();
        super.show();
    }

    private function build() {
        if (_built) {
            return;
        }
        _built = true;
        width = Math.min(maxSheetWidth, Screen.instance.actualWidth * widthRatio);
        for (i in 0..._items.length) {
            _list.addComponent(createButton(_items[i], i));
        }
        if (cancelLabel != null && cancelLabel.length > 0) {
            var cancelButton = new Button();
            cancelButton.id = "action-sheet-cancel";
            cancelButton.text = cancelLabel;
            cancelButton.percentWidth = 100;
            cancelButton.height = buttonHeight;
            cancelButton.addClass("action-sheet-cancel");
            cancelButton.registerEvent(MouseEvent.CLICK, function(_) cancel());
            addFooterComponent(cancelButton);
            dialogFooter.percentWidth = 100;
        }
    }

    private function createButton(item:ActionSheetItem, index:Int):Button {
        var button = new Button();
        button.text = item.detail != null && item.detail.length > 0 ? item.label + "\n" + item.detail : item.label;
        button.percentWidth = 100;
        button.height = item.detail != null && item.detail.length > 0 ? buttonHeight * 1.35 : buttonHeight;
        button.disabled = item.disabled == true;
        button.addClass("action-sheet-item");
        if (item.destructive == true) {
            button.addClass("action-sheet-destructive");
            button.styleString = destructiveStyle;
        }
        button.registerEvent(MouseEvent.CLICK, function(_) select(index));
        return button;
    }

    public override function centerDialogComponent(dialog:Dialog, validate:Bool = true) {
        if (!anchorBottom || dialogParent != null) {
            super.centerDialogComponent(dialog, validate);
            return;
        }
        if (validate) {
            dialog.syncComponentValidation();
        }
        var x = (Screen.instance.actualWidth - dialog.actualComponentWidth) / 2;
        var y = Screen.instance.actualHeight - dialog.actualComponentHeight - bottomMargin;
        dialog.moveComponent(x, Math.max(0, y));
    }

    public static function open(title:String, items:Array<ActionSheetItem>, ?message:String, ?onCancel:Void->Void):ActionSheet {
        var sheet = new ActionSheet(title, message);
        for (item in items) {
            sheet.addItem(item);
        }
        sheet.onCancel = onCancel;
        sheet.showDialog(true);
        return sheet;
    }

    public static function dismiss():Bool {
        if (current == null) {
            return false;
        }
        current.cancel();
        return true;
    }
}
