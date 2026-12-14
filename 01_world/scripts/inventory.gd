extends Resource

class_name Inv

# Inventory berbasis slot. Dipakai oleh player world 01.
@export var slots: Array[InvSlot]


# Menambah 1 item. Mengembalikan true jika berhasil, false jika inventory penuh.
func insert(item: InvItem) -> bool:
	# Cari slot yang sama dulu (stackable).
	for slot: InvSlot in slots:
		if slot != null and slot.item != null:
			var same_item: bool = slot.item == item
			# Fallback: stack juga jika nama sama (berguna saat resource instance berbeda).
			if not same_item and item.name != "" and slot.item.name == item.name:
				same_item = true
			if same_item:
				slot.amount += 1
				return true

	# Kalau belum ada, cari slot kosong.
	for slot: InvSlot in slots:
		if slot != null and slot.item == null:
			slot.item = item
			slot.amount = 1
			return true

	return false


# Mengurangi 1 item dari slot tertentu. Mengembalikan true jika berhasil.
func remove_one_from_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= slots.size():
		return false

	var slot: InvSlot = slots[slot_index]
	if slot == null or slot.item == null or slot.amount <= 0:
		return false

	slot.amount -= 1
	if slot.amount <= 0:
		slot.item = null
		slot.amount = 0

	return true
