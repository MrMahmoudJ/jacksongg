extends StaticBody3D

@onready var prompt_label: Label3D = $prompt_label


func interact():
	
	print("pick up item")
	queue_free()


func show_prompt():
	prompt_label.visible = true
	

func hide_prompt():
	prompt_label.visible = false
