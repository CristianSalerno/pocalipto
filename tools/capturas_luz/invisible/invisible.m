// VENTANA INVISIBLE PARA LAS PRUEBAS (solo Mac). Se carga dentro de Godot nada más que en las pruebas
// automáticas (lo pone godot_quieto.sh): la ventana existe y dibuja, pero no se ve, no pasa al
// frente, no se pone a pantalla completa y nunca toma el teclado ni el ratón.
#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>

static void cambiar(Class c, SEL s, id bloque) {
	Method m = class_getInstanceMethod(c, s);
	if (m) class_replaceMethod(c, s, imp_implementationWithBlock(bloque), method_getTypeEncoding(m));
}

static OSStatus no_transformar(const ProcessSerialNumber *p, ProcessApplicationTransformState t) { return 0; }
__attribute__((used)) static struct { const void *nuevo; const void *viejo; } interpuestos[]
	__attribute__((section("__DATA,__interpose"))) = {{(const void *)no_transformar, (const void *)TransformProcessType}};

static void esconder(NSWindow *v) {
	v.alphaValue = 0.0;
	v.ignoresMouseEvents = YES;
	[v orderBack:nil];
}

__attribute__((constructor)) static void empezar(void) {
	Class app = [NSApplication class], ven = [NSWindow class];
	Method politica = class_getInstanceMethod(app, @selector(setActivationPolicy:));
	BOOL (*vieja)(id, SEL, NSInteger) = (void *)method_getImplementation(politica);
	cambiar(app, @selector(setActivationPolicy:), ^BOOL(id yo, NSInteger p) {
		return vieja(yo, @selector(setActivationPolicy:), NSApplicationActivationPolicyAccessory);
	});
	cambiar(app, @selector(activateIgnoringOtherApps:), ^(id yo, BOOL si) {});
	cambiar(app, NSSelectorFromString(@"activate"), ^(id yo) {});
	cambiar([NSRunningApplication class], @selector(activateWithOptions:), ^BOOL(id yo, NSUInteger o) { return NO; });
	cambiar(ven, @selector(makeKeyAndOrderFront:), ^(NSWindow *v, id q) { esconder(v); });
	cambiar(ven, @selector(orderFront:), ^(NSWindow *v, id q) { esconder(v); });
	cambiar(ven, @selector(orderFrontRegardless), ^(NSWindow *v) { esconder(v); });
	cambiar(ven, @selector(makeKeyWindow), ^(NSWindow *v) {});
	cambiar(ven, @selector(toggleFullScreen:), ^(NSWindow *v, id q) {});
	cambiar(ven, @selector(occlusionState), ^NSUInteger(NSWindow *v) { return NSWindowOcclusionStateVisible; });
}
