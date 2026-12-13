extends Node
class_name TimeClass

var hour: int = 0
var minute: int = 0

func increase_time(amount: int):
	for i in amount:
		minute += 1
		if(minute >= 60):
			minute -= 60
			hour += 1
			
func decrease_time(amount: int):
	for i in amount:
		minute -= 1
		if(minute < 0):
			minute = 59
			hour -= 1



func set_time(h: int, m: int):
	hour = h
	minute = m
	while(minute >= 60):
		minute -= 60
		hour += 1

func time_to_string() -> String:
	var h_string: String = str(hour)
	var m_string: String = str(minute)
	
	if(hour < 10):
		h_string = "0" + str(hour)
	if(minute < 10):
		m_string = "0" + str(minute)
		
	return h_string + ':' + m_string
