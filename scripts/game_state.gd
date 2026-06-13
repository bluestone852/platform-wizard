extends Node

signal score_changed(new_score: int)
signal message_posted(text: String, is_success: bool)

var score: int = 0


func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)


func post_message(text: String, is_success: bool) -> void:
	message_posted.emit(text, is_success)
