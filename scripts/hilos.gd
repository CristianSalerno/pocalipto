extends RefCounted
## Esperar a una tarea de otro hilo SIN colgar el juego.
## Si la tarea lee o crea mallas, le pide cosas al dibujo, y el dibujo solo atiende desde el hilo
## principal: si este se queda parado en wait_for_task_completion, los dos se esperan para siempre
## (pasaba al volver al menú, cargar o salir mientras se amueblaba una casa). Aquí se le atiende mientras.

## El mundo se está quitando: lo que quede en la cola para él ya no sirve y las tareas acaban sin hacer nada.
## (Al salir recién llegado había decenas de parcelas en cola y la pantalla se quedaba quieta 4-10 segundos.)
## Lo encienden los módulos que esperan a sus tareas al irse; lo apaga mundo_3d.gd al empezar.
static var cerrando := false


static func esperar(tarea: int) -> void:
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		_atender_hasta(tarea)
	WorkerThreadPool.wait_for_task_completion(tarea)


static func _atender_hasta(tarea: int) -> void:
	while not WorkerThreadPool.is_task_completed(tarea):
		RenderingServer.force_sync()
		OS.delay_usec(200)
