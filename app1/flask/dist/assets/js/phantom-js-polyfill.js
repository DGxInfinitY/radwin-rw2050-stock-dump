(function (window) {
    try {
        new MouseEvent('test');
        return false; // No need to polyfill
    } catch (e) {
        // Need to polyfill - fall through
    }

    // Polyfills DOM4 MouseEvent

    var MouseEvent = function (eventType, params) {
        params = params || { bubbles: false, cancelable: false };
        var mouseEvent = document.createEvent('MouseEvent');
        mouseEvent.initMouseEvent(eventType, params.bubbles, params.cancelable, window, 0, 0, 0, 0, 0, false, false, false, false, 0, null);

        return mouseEvent;
    };

    MouseEvent.prototype = Event.prototype;

    window.MouseEvent = MouseEvent;

    // Element matches polyfill
    if (!Element.prototype.matches) {
        Element.prototype.matches =
            Element.prototype.matchesSelector ||
            Element.prototype.mozMatchesSelector ||
            Element.prototype.msMatchesSelector ||
            Element.prototype.oMatchesSelector ||
            Element.prototype.webkitMatchesSelector ||
            function(s) {
                var matches = (this.document || this.ownerDocument).querySelectorAll(s),
                    i = matches.length;
                while (--i >= 0 && matches.item(i) !== this) {}
                return i > -1;
            };
    }

    // Animation polyfill
    if (document.body.style.animation === undefined && CSSStyleDeclaration) {
        CSSStyleDeclaration.prototype.animation = '';
    }
    if (document.body.style['animation-name'] === undefined && CSSStyleDeclaration) {
        CSSStyleDeclaration.prototype['animation-name'] = '';
        CSSStyleDeclaration.prototype['animationName'] = '';
    }
    if (document.body.style['animation-duration'] === undefined && CSSStyleDeclaration) {
        CSSStyleDeclaration.prototype['animation-duration'] = '';
        CSSStyleDeclaration.prototype['animationDuration'] = '';
    }
    if (document.body.style['animation-play-state'] === undefined && CSSStyleDeclaration) {
        CSSStyleDeclaration.prototype['animation-play-state'] = '';
        CSSStyleDeclaration.prototype['animationPlayState'] = '';
    }
})(window);