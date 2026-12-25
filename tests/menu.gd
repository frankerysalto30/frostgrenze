extends Node
## Bilder vom Hauptmenue: --test=menu, landen in /tmp/r
func _ready()->void: run.call_deferred()
func run()->void:
	await get_tree().create_timer(1.0).timeout; var m:=get_tree().get_first_node_in_group("menu")
	await snap("menu1"); m._ask_new(3); await snap("menu2"); m._ask_rules(3); await snap("menu4"); m.side("Einstellungen ",func(q:VBoxContainer)->void: Settings.add(q); q.find_children("*","TabContainer",true,false)[0].current_tab=1); await snap("menu5"); m.side("Einstellungen  ",func(q:VBoxContainer)->void: Settings.add(q); q.find_children("*","TabContainer",true,false)[0].current_tab=2); await snap("menu6"); m.side("Einstellungen",func(q:VBoxContainer)->void: Settings.add(q)); var tc:=(m.right as Node).find_children("*","TabContainer",true,false); if tc.size(): tc[0].current_tab=tc[0].get_tab_count()-1
	await snap("menu3"); get_tree().quit()
func snap(n:String)->void:
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/r/s_%s.png"%n)
