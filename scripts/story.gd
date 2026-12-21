extends RefCounted
## Nhân vật, thoại theo tiến độ, ký ức và các cảnh truyện. Chi tiết: COT_TRUYEN.md

const NAMES := {
	"an": "An", "ba": "Bà Mơ", "thoren": "Ông Bền", "banhmi": "Cô Mật", "laochai": "Lão Sóng",
	"na": "Bé Na", "truonglang": "Trưởng làng Phúc", "me": "???",
	"tuu": "Bác Tửu", "vai": "Dì Lụa", "phong": "Chú Phong", "thi": "Chị Thì", "tinh": "Sơ Tĩnh",
	"moc": "Ông Mộc", "cang": "Lính Cang", "lang": "Lãng hát rong", "ngai": "Bà Ngải", "bin": "Cu Bin",
}
const MEMORY_BOND := 2

## Mỗi dòng: [ngày sớm nhất, manh mối cần có, các câu]. Lấy dòng khớp cuối cùng.
const TALK := {
	"ba": [
		[1, "", ["ba:Con về rồi! Gầy quá... Ruộng bí sau nhà bỏ trống lâu rồi, con trồng giúp bà nhé.", "ba:Trên bảng tin có mấy lá thư chưa ai đưa. Làm cho quen làng.", "an:Bà ơi, lá thư bà gửi con...", "ba:Thư nào? Bà có biết viết đâu con."]],
		[2, "", ["ba:Tối qua bà lại dọn thừa một cái bát. Già rồi, lẩm cẩm thật."]],
		[2, "nhan", ["an:Bà nhìn chiếc nhẫn này xem.", "ba:...Bà chưa thấy bao giờ. Sao tay bà lại run thế này?"]],
		[4, "gieng", ["ba:Con đừng ra giếng lúc tối. Giếng cạn lâu rồi, nghe thấy gì cũng là gió thôi."]],
	],
	"thoren": [
		[1, "", ["thoren:Về rồi đấy à. Đứng xa cái lò ra."]],
		[2, "nhan", ["thoren:Đường búa này... là tay tôi. Tôi đã rèn nó.", "thoren:Nhưng rèn cho ai thì tôi chịu. Đầu tôi trống trơn."]],
		[4, "trang", ["thoren:Dấu con mắt ấy, ngày xưa nhà nào cũng treo. Giờ chẳng còn cái nào."]],
	],
	"banhmi": [
		[1, "", ["banhmi:Ôi trời, An! Lớn bằng này rồi! Cô vẫn nướng bánh giờ này, ngày nào cũng y như ngày nào."]],
		[3, "", ["banhmi:Hôm nào cô cũng nướng thừa một ổ bánh mật. Chẳng biết để cho ai."]],
		[3, "da", ["banhmi:Phiến đá trong rừng à? Hồi bé cô hay ra đó chơi với... với ai nhỉ?"]],
	],
	"laochai": [
		[1, "", ["laochai:Cá ở bến dưới cầu câu cá ấy. Thấy phao chìm thì giật, đừng vội."]],
		[2, "nhan", ["laochai:Cá nuốt nhẫn à? Để lão ghi lại. Lão ghi hết, vì lão hay quên."]],
		[4, "gieng", ["laochai:Sổ lão có ghi: 'Đừng quên người hát.' Chữ của lão, mà lão không nhớ đã viết."]],
	],
	"na": [
		[1, "", ["na:{ac} ở kinh thành về hả? Em là Na, em bảy tuổi!"]],
		[2, "", ["na:Xem vạch đo chiều cao của em này! Vạch nào cũng trùng nhau, mười hai vạch luôn.", "an:...Mười hai năm?", "na:Mẹ bảo năm nào em cũng bảy tuổi. Vui mà!"]],
		[4, "", ["na:Đêm qua em thấy cô áo xanh cầm đèn đứng cạnh giếng. Cô ấy hỏi anh chị ăn cơm chưa."]],
	],
	"truonglang": [
		[1, "", ["truonglang:Chào mừng về Suối Lặng. Ở đây chẳng có gì thay đổi, cháu sẽ thấy dễ chịu."]],
		[3, "da", ["truonglang:Rừng tây nhiều rắn. Phiến đá cũ thôi, cháu đừng bận tâm."]],
		[4, "gieng", ["truonglang:Cháu nghe thấy rồi à.", "truonglang:Làng này mười hai năm không ai mất, không mùa nào đói. Về kinh đi, trước khi cháu làm hỏng nó."]],
	],
	"tuu": [
		[1, "", ["tuu:Quán Đom Đóm mở cửa! Rượu mận đầu mùa, ngọt như mọi năm."]],
		[2, "", ["tuu:Tối nào cũng đúng ngần ấy khách, gọi đúng ngần ấy món. Buôn bán thế thì nhàn thật."]],
		[4, "", ["tuu:Sau quầy có một cái cốc khắc chữ H. Ta lau nó mỗi ngày mà chẳng biết của ai."]],
	],
	"vai": [
		[1, "", ["vai:Vải lanh đây! Cháu cần may áo mới không?"]],
		[2, "", ["vai:Dì còn giữ một súc vải xanh thẫm, có người đặt may áo choàng rồi không tới lấy."]],
		[4, "", ["vai:Áo choàng xanh... hình như dì đã may nó một lần rồi. May xong thì ai mặc nhỉ?"]],
	],
	"phong": [
		[1, "", ["phong:Cối xay quay đều là làng no bụng. Đơn giản thế thôi."]],
		[2, "", ["phong:Gió ở đây không bao giờ đổi hướng. Mười mấy năm, cánh cối chưa trệch một lần."]],
		[4, "", ["phong:Đêm lặng gió mà cối vẫn quay. Quay đúng theo nhịp một bài hát."]],
	],
	"thi": [
		[1, "", ["thi:Lại đây phụ chị cho bò ăn nào! Ơ, người thành phố sợ bò à?"]],
		[2, "", ["thi:Con bê nhà chị sinh mười hai năm rồi mà vẫn là bê. Lạ nhỉ, giờ chị mới để ý."]],
		[4, "", ["thi:Nếu mọi thứ lớn lên được, chắc bò nhà chị đã đầy chuồng. Chị chẳng biết nên mong hay sợ."]],
	],
	"tinh": [
		[1, "", ["tinh:Bình an cho con. Nhà nguyện lúc nào cũng mở."]],
		[2, "", ["tinh:Sổ rửa tội ghi tên con, nhưng dòng tên người mẹ bị nhoè nước."]],
		[4, "", ["tinh:Ta đã cầu nguyện cho \"người dưới nước\" suốt mười hai năm mà không hiểu mình cầu cho ai."]],
	],
	"moc": [
		[1, "", ["moc:Ta trông nghĩa trang. Việc nhàn nhất làng."]],
		[2, "", ["moc:Mười hai năm không phải đào cái huyệt nào. Cái xẻng gỉ cả rồi."]],
		[4, "", ["moc:Có một nấm mộ không bia. Bên dưới rỗng. Ta đào nó cho ai, ta quên mất."]],
	],
	"cang": [
		[1, "", ["cang:Đứng lại! À, người nhà Bà Mơ. Đi đi."]],
		[2, "", ["cang:Ta được lệnh không cho ai ra khỏi làng ban đêm. Lệnh từ bao giờ thì chịu."]],
		[4, "", ["cang:Trưởng làng dặn ta canh cái giếng. Canh người ngoài vào, hay canh thứ gì ra?"]],
	],
	"lang": [
		[1, "", ["lang:Một đồng một khúc hát! Không có thì nghe ké cũng được."]],
		[2, "", ["lang:Lạ lắm, ta đi trăm làng, chỉ ở đây ta không soạn nổi bài mới."]],
		[4, "", ["lang:Có một điệu ru cứ luẩn quẩn trong đầu. Hát tới câu thứ ba là tắt tiếng."]],
	],
	"ngai": [
		[1, "", ["ngai:Đừng giẫm lên rau má của bà."]],
		[2, "", ["ngai:Lá quên mọc đầy quanh giếng. Uống nhiều thì tên mình cũng chẳng nhớ."]],
		[4, "", ["ngai:Muốn nhớ thì đừng hỏi thuốc. Hãy làm cho người ta một việc tử tế, ký ức tự về."]],
	],
	"bin": [
		[1, "", ["bin:Chơi trốn tìm không? Em trốn giỏi nhất làng!"]],
		[2, "", ["bin:Em trốn trong miếu cũ thấy có tờ giấy rách. Em không biết đọc."]],
		[4, "", ["bin:Cô áo xanh chơi trốn tìm giỏi hơn em. Cô ấy trốn dưới giếng, chẳng ai đi tìm."]],
	],
	"me": [
		[5, "", ["me:...Con ăn cơm chưa?", "an:Cô là ai?", "me:Nếu con còn phải hỏi, thì lời ru vẫn còn giữ con. Đi hỏi những người từng thương mẹ."]],
	],
}

const MEMORIES := {
	"ba": ["ba:Bà nhớ ra một chuyện... cái bát thừa ấy. Bà có một đứa con gái.", "ba:Nó tên Hạ."],
	"thoren": ["thoren:Người đặt tôi rèn nhẫn là một người đàn bà. Cô ấy bảo: 'Để con tôi còn nhận ra tôi.'"],
	"banhmi": ["banhmi:Hạ! Bạn thân nhất của cô. Bánh mật là để cho Hạ. Sao cô quên được cơ chứ..."],
	"laochai": ["laochai:Đây, trang sổ mười hai năm trước: 'Đêm nước dâng, cô Hạ xuống giếng. Cô ấy hát.'"],
}

## Cảnh có tranh: danh sách [tên ảnh, câu dẫn].
const INTRO := [
	["scene_letter", "Mười hai năm ở kinh thành. Ngày nào cũng sổ sách, nến cháy và những bữa ăn vội."],
	["scene_letter", "Rồi một lá thư tới, không đề tên người gửi: \"Về đi con.\""],
	["scene_letter", "Mình không nhớ nét chữ ấy. Vậy mà đọc xong, mắt cứ cay."],
	["scene_cart", "Bác đánh xe: Sắp tới rồi đấy! Làng Suối Lặng vẫn y như xưa, chẳng có gì thay đổi đâu."],
	["scene_cart", "Chẳng có gì thay đổi... Mình mong là thế."],
]
const WELL := [
	["scene_well", "Đáy giếng cạn... lại có nước. Có người đang hát."],
	["scene_well", "Bài hát ru mình từng thuộc. Dưới chân người ấy, một thứ rất lớn đang nhắm mắt."],
	["scene_well", "Giọng hát khựng lại, gọi đúng tên ở nhà của mình. Rồi tất cả tối om."],
]


## Chương 5: lời của mẹ dưới đáy giếng.
static func descend(game: RefCounted) -> Array:
	var pages := [
		["scene_well", "Sợi dây thừng mục kẽo kẹt. Càng xuống sâu, tiếng hát càng rõ."],
		["scene_well", "Mẹ: An... con lớn thế này rồi."],
		["scene_well", "An: Mẹ. Con nhớ ra rồi. Con xin lỗi vì đã quên."],
		["scene_well", "Mẹ: Không phải lỗi của con. Lời ru lấy đi tên mẹ để đổi lấy giấc ngủ của Nó."],
		["scene_well", "Mẹ: Giọng mẹ sắp tắt. Phải có người quyết định, mà mẹ không quyết thay con được."],
	]
	if game.memories.size() >= game.ALL_MEMORIES:
		pages.append(["scene_well", "Trên miệng giếng có ánh đèn. Bà, ông Bền, cô Mật, lão Sóng... họ đã nhớ, và họ đã tới."])
	return pages


const CHOICES := [
	{"id": "thay", "icon": "item_rune", "title": "Thay mẹ hát"},
	{"id": "dut", "icon": "item_page", "title": "Dứt lời ru"},
	{"id": "cung", "icon": "item_lantern", "title": "Cả làng cùng hát"},
]

const ENDINGS := {
	"thay": [
		["scene_stay", "An đặt tay lên mắt mình và cất giọng. Mẹ lặng đi, rồi được dòng nước đẩy lên trên."],
		["scene_stay", "Sáng hôm sau, Suối Lặng vẫn y như xưa. Bà Mơ có con gái về. Bà không nhớ mình từng có cháu."],
		["scene_stay", "Chỉ con mèo đen đêm nào cũng ngồi bên giếng.\nKẾT 1/3: Người Giữ Mắt"],
	],
	"dut": [
		["scene_break", "An nắm tay mẹ. \"Thôi hát đi mẹ. Mình về.\""],
		["scene_break", "Lá rụng lần đầu sau mười hai năm. Sông dâng đục, ruộng mất một mùa. Bé Na mọc răng khôn."],
		["scene_break", "Làng sẽ già đi, sẽ đói, sẽ có người mất. Nhưng không ai phải quên ai nữa.\nKẾT 2/3: Mùa Thay Lá"],
	],
	"cung": [
		["scene_together", "Bà Mơ hát trước, giọng run. Rồi ông Bền, cô Mật, lão Sóng, rồi cả làng."],
		["scene_together", "Không ai thuộc trọn bài. Mỗi người một câu, và thế là đủ để Nó ngủ tiếp."],
		["scene_together", "Mẹ bước lên khỏi giếng lúc trời sáng. Từ nay đêm nào cũng có một nhà thức, thay phiên nhau.\nKẾT 3/3: Quê Nhà"],
	],
}


## Thay chỗ xưng hô theo giới tính người chơi.
static func address(text: String, gender: String) -> String:
	return text.replace("{ac}", "Chị" if gender == "f" else "Anh")


## Trả về các câu "người:lời" khi bắt chuyện; trả ký ức khi đã đủ thân.
static func talk(game: RefCounted, who: String) -> Array:
	if MEMORIES.has(who) and game.found.has("gieng") and game.bond.get(who, 0) >= MEMORY_BOND and not game.memories.has(who):
		game.memories.append(who)
		return MEMORIES[who]
	var lines: Array = []
	for entry in TALK[who]:
		if game.day >= entry[0] and (entry[1] == "" or game.found.has(entry[1])):
			lines = entry[2]
	return lines


static func chapter(game: RefCounted) -> String:
	if not game.endings.is_empty():
		return "Đã xem %d/3 cái kết" % game.endings.size()
	if not game.memories.is_empty():
		return "Chương 4: Gom ký ức"
	if game.day >= 4:
		return "Chương 3: Vết nứt"
	return "Chương 2: Ngày lành" if game.day >= 2 else "Chương 1: Trở về"
