package haxe.ui.events;

class SearchEvent extends UIEvent {
    public static final SEARCH:EventType<SearchEvent> = EventType.name("search");

    public var query:String = "";

    public function new(type:String, bubble:Null<Bool> = false, data:Dynamic = null) {
        super(type, bubble, data);
    }

    public override function clone():SearchEvent {
        var c:SearchEvent = new SearchEvent(this.type);
        c.query = this.query;
        c.type = this.type;
        c.bubble = this.bubble;
        c.target = this.target;
        c.data = this.data;
        c.canceled = this.canceled;
        postClone(c);
        return c;
    }
}
