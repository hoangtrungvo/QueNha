# Quê Nhà (tên tạm)

Game 2D top-down, trung cổ, nhịp đời thường. Người con xa nhà về quê, làm việc vặt mỗi ngày, rồi dần nhận ra làng không còn đơn giản như trước.

## Vòng chơi một ngày
Sáng dậy → tưới ruộng, nhận thư, câu cá, trò chuyện → tối về ngủ → cây lớn, thư mới, câu chuyện nhích thêm.

## Mạch truyện (đề xuất, sửa thoải mái)
1. **Trở về** (cảnh xe ngựa): lá thư "Về đi con" mà nét chữ không phải của bà.
2. **Bình yên**: học lại việc đồng áng, gặp lại dân làng.
3. **Vết nứt**: bà nói không gửi thư; chiếc nhẫn khắc con mắt trong bụng cá.
4. **Đi tìm**: phiến đá trong rừng tây, tiếng gọi dưới giếng.
5. **Sự thật** (chưa viết): mẹ liên quan gì tới dấu con mắt? Vì sao dân làng nói "chẳng có gì thay đổi"?

## Đã có trong bản chơi thử
Cảnh cắt mở đầu, một làng, gieo/tưới/thu hoạch, giao thư, câu cá, ngủ qua ngày, ngày và đêm, sổ tay, 3 manh mối.

## Chưa có
Hội thoại riêng theo độ thân, nâng cấp dụng cụ, thứ để tiêu tiền ngoài hạt giống.

## Điều khiển
WASD/mũi tên đi · giữ Shift để chạy · E/Space tương tác · 1–5 hoặc lăn chuột chọn dụng cụ · G tặng quà · M bản đồ · Esc menu · Q đổi loại hạt · B túi đồ · chuột trái dùng · J sổ tay · F5 lưu · Esc đóng

## Tạo nhân vật
Chọn nam/nữ, kiểu tóc, màu tóc, màu da, màu áo khi chơi mới; đổi lại từ màn đầu (phím 3). Tranh truyện đổi theo giới tính, còn màu tóc và áo trong tranh giữ nâu và xanh.

## Lưu game
Tự lưu khi ngủ dậy, sau mỗi cái kết, mỗi 30 giây và khi đóng cửa sổ. Mở lại sẽ có "Chơi tiếp / Chơi mới"; chơi mới thì bản cũ được chép sang `save.json.bak`.
File nằm ở `%APPDATA%\Godot\app_userdata\Quê Nhà\save.json`.

## Chạy
```powershell
& "D:\Godot_v4.8-stable_win64.exe" --path "D:\2D\QueNha"
```
Test luật chơi:
```powershell
& "D:\Godot_v4.8-stable_win64_console.exe" --headless --path "D:\2D\QueNha" -s tests/test_game.gd
```

Test đi tới được mọi điểm: thay `test_game.gd` bằng `test_world.gd`.

## Hình ảnh
Ảnh gốc (tạo bằng j97, gemini-3-pro-image) ở `art_src/`; chạy `python tools/make_sprites.py` để cắt lại vào `assets/`.

Chơi tự động: `tests/test_play.gd`.

## Làm nông và buôn bán
- Năng lượng (thanh dọc góc phải): cuốc 3, tưới 2, câu 4, liềm và gieo 1. Ăn đồ trong túi (B) để hồi sức. Ngủ đầy sức; quá 23 giờ thì ngất và dậy chỉ còn nửa.
- Ruộng: cuốc → gieo → tưới → gặt, mỗi bước đúng dụng cụ. Nông sản và cá vào túi, đem ra quầy ở chợ bán.
- Cây: củ cải (2 ngày tưới), cà rốt (3), bí (3), ngô (4), dâu rừng (4, chỉ đổi được).
- Ruộng tự do: cầm cuốc, đứng trước ô cỏ trống bấm E để khai ruộng mới ở bất kỳ đâu (tối đa 240 ô).
- Khai hoang: 24 ô đất hoang phía nam ruộng nhà. Cỏ dùng liềm; đá 2 nhát cuốc (được đá); gốc cây 3 nhát (được gỗ).
- Đổi hạt: Dì Lụa, Ông Mộc, Bà Ngải, Bé Na, mỗi người một lần một ngày. Số liệu nằm trong `scripts/game.gd`.

## Làng sống
- Lịch sinh hoạt trong `scripts/schedule.gd`; 22 giờ đa số đi ngủ. Bước chân dựng bằng code từ ảnh đứng.
- Thời tiết lặp theo tuần: nắng (bóng mây), sương, mưa, gió cuốn lá, nắng, giông chớp sấm, nắng. Mưa và giông tự tưới. Đèn và đom đóm ban đêm, nước chảy, cây đung đưa, nhạc ngày/đêm soạn bằng code.
- Cá rô, cá chép (hồ), cá trê (sau 18 giờ), cá vàng (hiếm, hay gặp khi mưa).
- Vuốt ve gia súc hai ngày liền để lấy trứng, sữa, len. G tặng quà mỗi người một lần một ngày.
- Vào được nhà mình và ba nhà (khi không có thư cần giao). Ngủ ở giường.
- Xuất bản Windows: `Godot --headless --path . --export-release Windows build/QueNha.exe`.

## Nhạc và âm thanh theo mùa
- `scripts/music.gd`: 4 giai điệu mùa (xuân tươi, hạ rộn, thu trầm, đông chuông thưa), mỗi mùa có bản ban đêm chậm hơn, và nhạc lễ hội ở quảng trường. Nhạc dựng dần trong vài khung hình, không giật.
- Âm thanh nền: gió (thu đông, gió, giông), mưa, suối (nhỏ dần khi xa nước), chim (xuân, hạ), ếch và dế (hạ đêm), dế (thu đêm), cú (thu, đông đêm), lá xào xạc (thu), chuông nhà nguyện 7, 12, 18 giờ.
- Bước chân: cỏ, tuyết (mùa đông), gỗ (trong nhà). Trong nhà nhạc nhỏ lại.
- Tắt nhạc và tắt tiếng riêng trong menu (Esc). Chạy `tests/test_music.gd` để kiểm tra nhạc.

