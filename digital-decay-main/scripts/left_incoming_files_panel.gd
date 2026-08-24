extends PanelContainer

@export var file_card_scene: PackedScene # 选节点，在右侧 Inspector 里的这里把 FileCard.tscn 拖进来！
@onready var container = $ScrollContainer/VBoxContainer # 请确保这里的路径对应你的 VBoxContainer 节点

func _ready():
	# 监听数据更新信号
	FileManager.pending_files_updated.connect(_on_pending_files_updated)
	# 初始化渲染当前已有的待处理文件
	_on_pending_files_updated(FileManager.pending_files)

func _on_pending_files_updated(files: Array[FileItem]):
	if container == null:
		push_error("IncomingFilesPanel: 找不到 container 容器节点，请检查路径！")
		return
		
	# 清空旧卡片
	for child in container.get_children():
		child.queue_free()
		
	# 实例化并添加新卡片
	for file in files:
		if file_card_scene == null:
			push_error("IncomingFilesPanel: 未在 Inspector 中分配 FileCard.tscn！")
			return
			
		var card = file_card_scene.instantiate()
		container.add_child(card)
		card.setup(file)
