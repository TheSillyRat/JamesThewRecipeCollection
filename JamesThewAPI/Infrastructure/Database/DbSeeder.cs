using System.Security.Cryptography;
using System.Text;
using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Infrastructure.Database;

public static class DbSeeder
{
    public static async Task SeedAsync(ApplicationDbContext db)
    {
        if (await db.Users.AnyAsync())
        {
            await SeedFeedbackIfEmptyAsync(db);
            return;
        }

        var now = DateTime.UtcNow;

        // 1. Seed Users (Admin, Active Yearly Member, Expired Monthly Member, Second Active Member)
        var chefJames = new User
        {
            FullName = "Chef James Thew",
            Email = "james@jamesthew.com",
            PasswordHash = HashPassword("Admin123!"),
            Phone = "+84 28 3898 1204",
            City = "Ho Chi Minh City",
            Bio = "Five-star hotel executive chef, cookbook author, and weekend cookery mentor.",
            AvatarUrl = "/uploads/seed/recipe-cavatelli.jpg",
            PreferredLang = "en",
            Role = "Admin",
            IsActive = true,
            CreatedAt = now.AddMonths(-12)
        };

        var minhAnh = new User
        {
            FullName = "Minh Anh Tran",
            Email = "member@jamesthew.com",
            PasswordHash = HashPassword("Member123!"),
            Phone = "+84 908 112 233",
            City = "Ho Chi Minh City",
            Bio = "Weekend home baker obsessed with hand-rolled pasta and seasonal citrus tonics.",
            AvatarUrl = "/uploads/seed/recipe-carrot-tonic.jpg",
            PreferredLang = "en",
            Role = "Member",
            IsActive = true,
            CreatedAt = now.AddMonths(-6)
        };

        var hoangNam = new User
        {
            FullName = "Hoang Nam Nguyen",
            Email = "expired@jamesthew.com",
            PasswordHash = HashPassword("Member123!"),
            Phone = "+84 912 445 678",
            City = "Da Nang",
            Bio = "Exploring classic Vietnamese and Italian comfort sauces from home.",
            AvatarUrl = "/uploads/seed/recipe-cauliflower.jpg",
            PreferredLang = "vi",
            Role = "Member",
            IsActive = true,
            CreatedAt = now.AddMonths(-4)
        };

        var marco = new User
        {
            FullName = "Marco Bellini",
            Email = "marco@jamesthew.com",
            PasswordHash = HashPassword("Member123!"),
            Phone = "+39 02 5550 1928",
            City = "Milan",
            Bio = "Risotto enthusiast and yearly subscriber sharing family regional tips.",
            AvatarUrl = "/uploads/seed/recipe-risotto.jpg",
            PreferredLang = "en",
            Role = "Member",
            IsActive = true,
            CreatedAt = now.AddMonths(-5)
        };

        db.Users.AddRange(chefJames, minhAnh, hoangNam, marco);
        await db.SaveChangesAsync();

        // 2. Seed Subscription Plans ($10 Monthly / $100 Yearly)
        var monthlyPlan = new SubscriptionPlan
        {
            Code = "monthly",
            NameEn = "Monthly Membership ($10/mo)",
            NameVi = "Monthly Membership ($10/mo)", // Changed to English as requested
            PriceUsd = 10.00m,
            DurationDays = 30,
            IsActive = true
        };

        var yearlyPlan = new SubscriptionPlan
        {
            Code = "yearly",
            NameEn = "Yearly Membership ($100/yr)",
            NameVi = "Yearly Membership ($100/yr)", // Changed to English as requested
            PriceUsd = 100.00m,
            DurationDays = 365,
            IsActive = true
        };

        db.SubscriptionPlans.AddRange(monthlyPlan, yearlyPlan);
        await db.SaveChangesAsync();

        // 3. Seed Subscriptions & Transactions
        var minhAnhSub = new Subscription
        {
            UserId = minhAnh.Id,
            PlanId = yearlyPlan.Id,
            Status = "Active",
            StartDate = now.AddDays(-5),
            EndDate = now.AddDays(360)
        };

        var hoangNamSub = new Subscription
        {
            UserId = hoangNam.Id,
            PlanId = monthlyPlan.Id,
            Status = "Expired",
            StartDate = now.AddDays(-45),
            EndDate = now.AddDays(-15)
        };

        var marcoSub = new Subscription
        {
            UserId = marco.Id,
            PlanId = monthlyPlan.Id,
            Status = "Active",
            StartDate = now.AddDays(-10),
            EndDate = now.AddDays(20)
        };

        db.Subscriptions.AddRange(minhAnhSub, hoangNamSub, marcoSub);
        await db.SaveChangesAsync();

        db.PaymentTransactions.AddRange(
            new PaymentTransaction
            {
                UserId = minhAnh.Id,
                SubscriptionId = minhAnhSub.Id,
                Method = "VietQR",
                AmountUsd = 100.00m,
                AmountVnd = 2540000m,
                ReceiptCode = "JT-REC-20261217-0042",
                Status = "Paid",
                CreatedAt = now.AddDays(-5)
            },
            new PaymentTransaction
            {
                UserId = hoangNam.Id,
                SubscriptionId = hoangNamSub.Id,
                Method = "Card",
                AmountUsd = 10.00m,
                CardBrand = "VISA",
                CardLast4 = "4242",
                ReceiptCode = "JT-REC-20261107-0018",
                Status = "Paid",
                CreatedAt = now.AddDays(-45)
            },
            new PaymentTransaction
            {
                UserId = marco.Id,
                SubscriptionId = marcoSub.Id,
                Method = "Card",
                AmountUsd = 10.00m,
                CardBrand = "MASTERCARD",
                CardLast4 = "5555",
                ReceiptCode = "JT-REC-20261212-0039",
                Status = "Paid",
                CreatedAt = now.AddDays(-10)
            });
        await db.SaveChangesAsync();

        // 4. Seed 4 Culinary Categories
        var catJuices = CreateCategory("juices", 1, "Pressed Juices", "Nước Ép");
        var catNonVeg = CreateCategory("non-vegetarian", 2, "Non-Vegetarian", "Món Mặn");
        var catVeg = CreateCategory("vegetarian", 3, "Vegetarian", "Món Chay");
        var catItalian = CreateCategory("italian", 4, "Italian", "Món Ý");

        db.Categories.AddRange(catJuices, catNonVeg, catVeg, catItalian);
        await db.SaveChangesAsync();

        // 5. Seed 14 Bilingual Recipes (Free + Premium across all 4 categories for 3-page pagination)
        var recipes = new List<Recipe>
        {
            BuildRecipe(
                "hand-rolled-ricotta-cavatelli", catItalian.Id, chefJames.Id, "/uploads/seed/recipe-cavatelli.jpg", 4, true, now.AddDays(-1), 248,
                "Hand-Rolled Ricotta Cavatelli with Burst Cherry Tomatoes",
                "This is the weekend-class pasta I teach first—no pasta machine needed, just warm fingertips and good whole-milk ricotta.",
                "Mì Cavatelli Phô Mai Ricotta Sốt Cà Chua Bi Nướng",
                "Đây là món mì đầu tiên tôi dạy ở lớp cuối tuần—không cần máy cán mì, chỉ cần đôi tay và phô mai ricotta tươi nguyên kem.",
                [
                    new("Drained whole-milk ricotta", "Phô mai ricotta đã ép ráo nước", 250m, "g", 1m, "cup", true),
                    new("Semolina or 00 flour", "Bột mì số 00 hoặc bột semolina", 280m, "g", 2.2m, "cups", true),
                    new("Ripe cherry tomatoes", "Cà chua bi chín mọng", 400m, "g", 14m, "oz", true),
                    new("Extra-virgin olive oil", "Dầu ô-liu nguyên chất", 45m, "ml", 3m, "tbsp", true),
                    new("Torn sweet basil leaves", "Lá húng quế tây xé nhỏ", 15m, "g", 0.5m, "cup", true)
                ],
                new[]
                {
                    ("Mix ricotta, flour, and 1 tsp salt into a supple dough; rest 15 minutes under a damp towel.", "Trộn ricotta, bột mì và 1 thìa cà phê muối thành khối bột mịn; ủ 15 phút dưới khăn ẩm.", 900),
                    ("Roll dough into ropes, cut 2 cm pillows, and drag each with your thumb to form hollow ridges.", "Se bột thành dải dài, cắt miếng 2 cm rồi miết nhẹ bằng ngón cái tạo rãnh ôm sốt.", 0),
                    ("Blister garlic and cherry tomatoes in olive oil over medium heat until skins split into a silky sauce.", "Áp chảo tỏi lát và cà chua bi cùng dầu ô-liu ở lửa vừa đến khi vỏ cà chua nứt và tạo sốt sánh.", 480),
                    ("Boil cavatelli in salted water until they float, toss into the tomato pan with 60 ml pasta water and basil.", "Luộc mì trong nước muối sôi đến khi nổi, trút thẳng vào chảo sốt cùng 60 ml nước luộc mì và húng quế.", 240)
                }),

            BuildRecipe(
                "pan-seared-duck-breast-spiced-plum", catNonVeg.Id, chefJames.Id, "/uploads/seed/recipe-duck-breast.jpg", 2, false, now.AddDays(-2), 412,
                "Pan-Seared Duck Breast with Spiced Plum Reduction",
                "Start with a stone-cold pan. Rendering the fat slowly gives glass-crisp skin while keeping the center blushing rose.",
                "Ức Vịt Áp Chảo Da Giòn Sốt Mận Đỏ Thảo Mộc",
                "Hãy luôn bắt đầu từ chiếc chảo nguội hẳn. Rút mỡ chậm ở lửa nhỏ cho lớp da giòn tan như thủy tinh mà thịt bên trong vẫn hồng mọng.",
                [
                    new("Duck breast, skin scored in diamonds", "Ức vịt khứa da hình quả trám", 420m, "g", 14.8m, "oz", true),
                    new("Red plums, pitted and quartered", "Mận đỏ tách hạt bổ tư", 180m, "g", 6.3m, "oz", true),
                    new("Dry red wine", "Rượu vang đỏ khô", 120m, "ml", 0.5m, "cup", true),
                    new("Star anise & fresh thyme sprigs", "Hoa hồi & nhánh xạ hương tươi", null, null, null, null, false)
                ],
                new[]
                {
                    ("Place seasoned duck breast skin-side down in a cold heavy skillet; render over low heat for 12 minutes.", "Đặt ức vịt úp da vào chảo nguội, rút mỡ chậm ở lửa nhỏ trong 12 phút.", 720),
                    ("Flip and sear flesh side 3 minutes until internal temperature reaches 54°C; rest 8 minutes.", "Lật mặt thịt áp chảo 3 phút đến khi lõi đạt 54°C; để thịt nghỉ 8 phút.", 480),
                    ("Simmer red plums, red wine, and star anise until glossy; spoon over sliced duck breast.", "Đun sánh mận đỏ, vang đỏ và hoa hồi; rưới sốt lên ức vịt thái lát.", 360)
                }),

            BuildRecipe(
                "roasted-carrot-ginger-orange-tonic", catJuices.Id, chefJames.Id, "/uploads/seed/recipe-carrot-tonic.jpg", 2, true, now.AddDays(-3), 189,
                "Roasted Carrot, Ginger & Valencia Orange Tonic",
                "Roasting the carrots for ten minutes before juicing wakes up their natural sugars and removes any raw earthy edge.",
                "Nước Ép Cà Rốt Nướng, Gừng & Cam Vàng",
                "Nướng sơ cà rốt đúng 10 phút trước khi ép giúp đánh thức vị ngọt tự nhiên và làm dịu hoàn toàn mùi hăng sống.",
                [
                    new("Baby carrots, scrubbed", "Cà rốt non rửa sạch", 350m, "g", 12.3m, "oz", true),
                    new("Fresh Valencia orange juice", "Nước cam vàng tươi vắt", 240m, "ml", 1m, "cup", true),
                    new("Fresh ginger root, peeled", "Gừng tươi gọt vỏ", 15m, "g", 0.5m, "oz", true),
                    new("Raw wildflower honey", "Mật ong hoa rừng", 15m, "ml", 1m, "tbsp", true)
                ],
                new[]
                {
                    ("Roast whole carrots at 200°C until lightly blistered, then cool 5 minutes.", "Nướng nguyên củ cà rốt ở 200°C đến khi vỏ hơi xém nhẹ, để nguội 5 phút.", 600),
                    ("Pass carrots and ginger through a slow juicer into a chilled pitcher.", "Ép chậm cà rốt cùng gừng tươi vào bình thủy tinh đã làm lạnh.", 0),
                    ("Whisk in orange juice, honey, and sea salt; serve over clear ice.", "Khuấy đều nước cam, mật ong và nhúm muối biển; dùng ngay với đá viên.", 0)
                }),

            BuildRecipe(
                "saffron-risotto-alla-milanese", catItalian.Id, chefJames.Id, "/uploads/seed/recipe-risotto.jpg", 4, false, now.AddDays(-4), 356,
                "Saffron Risotto alla Milanese with Brown Butter Sage",
                "Blooming saffron threads in warm stock first gives the Carnaroli rice luminous amber color and velvety wave.",
                "Cơm Ý Risotto Nhụy Hoa Nghệ Tây & Bơ Nâu Lá Xô Thơm",
                "Ngâm nở nhụy nghệ tây trong nước dùng ấm trước giúp hạt cơm Carnaroli lên màu hổ phách óng ả và mềm mượt.",
                [
                    new("Carnaroli or Arborio rice", "Gạo Ý Carnaroli hoặc Arborio", 320m, "g", 1.5m, "cups", true),
                    new("Warm chicken or vegetable stock", "Nước dùng gà hoặc rau củ nóng", 1100m, "ml", 4.5m, "cups", true),
                    new("Saffron threads, steeped", "Nhụy hoa nghệ tây ngâm nở", 1m, "g", 0.5m, "tsp", true),
                    new("Aged Parmigiano-Reggiano", "Phô mai Parmigiano-Reggiano bào mịn", 80m, "g", 0.75m, "cup", true)
                ],
                new[]
                {
                    ("Steep saffron threads in 100 ml warm stock for 10 minutes.", "Ngâm nhụy nghệ tây trong 100 ml nước dùng ấm khoảng 10 phút.", 600),
                    ("Toast rice with shallots in butter, deglaze with dry white wine, and ladle hot stock gradually.", "Rang gạo cùng hành tím và bơ, thêm vang trắng rồi chan từng muôi nước dùng nóng.", 1080),
                    ("Finish off heat with cold butter, Parmigiano, and crispy brown-butter sage leaves.", "Tắt bếp, đánh bông bơ lạnh, phô mai và phủ lá xô thơm chiên bơ nâu.", 180)
                }),

            BuildRecipe(
                "charred-cauliflower-steaks-tahini", catVeg.Id, chefJames.Id, "/uploads/seed/recipe-cauliflower.jpg", 4, true, now.AddDays(-5), 215,
                "Charred Cauliflower Steaks with Tahini & Crispy Chickpeas",
                "Press the cauliflower flat with a heavy skillet so every floret caramelizes golden brown before finishing in the oven.",
                "Súp Lơ Áp Chảo Sốt Mè Rang & Đậu Gà Giòn",
                "Ép nhẹ súp lơ bằng đáy chảo nặng để từng nhánh chín vàng giòn cạnh trước khi nướng chín đều.",
                [
                    new("Large cauliflower head, sliced into steaks", "Bông cải trắng cắt lát dày", 750m, "g", 26m, "oz", true),
                    new("Roasted tahini paste", "Sốt mè rang tahini", 60m, "ml", 0.25m, "cup", true),
                    new("Cooked chickpeas, patted dry", "Đậu gà luộc thấm khô", 200m, "g", 1m, "cup", true)
                ],
                new[]
                {
                    ("Sear cauliflower steaks in olive oil 4 minutes per side until deeply caramelized.", "Áp chảo súp lơ với dầu ô-liu 4 phút mỗi mặt đến khi vàng xém.", 480),
                    ("Roast spiced chickpeas at 200°C until crisp and nutty.", "Nướng đậu gà tẩm gia vị ở 200°C đến khi giòn rụm.", 900),
                    ("Whisk tahini with lemon juice and warm water; drizzle generously over plated steaks.", "Đánh mịn tahini với nước cốt chanh và nước ấm; rưới đều lên đĩa súp lơ.", 0)
                }),

            BuildRecipe(
                "clarified-green-apple-celery-detox", catJuices.Id, chefJames.Id, "/uploads/seed/recipe-green-apple-detox.jpg", 2, false, now.AddDays(-6), 174,
                "Clarified Green Apple, Celery & Basil Hotel Detox",
                "Strained through chilled cheesecloth for crystal-clear five-star hotel breakfast bar service.",
                "Nước Ép Táo Xanh, Cần Tây & Húng Quế Thanh Lọc",
                "Lọc qua vải mỏng ướp lạnh để đạt độ trong mượt chuẩn quầy sáng khách sạn 5 sao.",
                [
                    new("Granny Smith green apples", "Táo xanh Granny Smith", 300m, "g", 10.5m, "oz", true),
                    new("Crisp celery stalks", "Nhánh cần tây tươi giòn", 180m, "g", 6.3m, "oz", true),
                    new("Sweet basil & lime zest", "Lá húng quế & vỏ chanh xanh", 12m, "g", 0.4m, "oz", true)
                ],
                new[]
                {
                    ("Cold-press apples, celery, and basil immediately over a bowl of ice.", "Ép lạnh táo xanh, cần tây và húng quế trực tiếp lên âu đá.", 0),
                    ("Strain twice through fine muslin cloth and serve in frosted coupe glasses.", "Lọc hai lần qua khăn vải mịn và thưởng thức trong ly ướp lạnh.", 300)
                }),

            BuildRecipe(
                "braised-short-ribs-barolo-polenta", catNonVeg.Id, chefJames.Id, "/uploads/seed/recipe-braised-short-ribs.jpg", 4, false, now.AddDays(-7), 305,
                "Red Wine Braised Beef Short Ribs over Creamy Polenta",
                "Low-and-slow hotel braising turns tough marbling into spoon-tender richness with zero stress on serving night.",
                "Sườn Bò Hầm Rượu Vang Đỏ Kèm Cháo Ngô Polenta Béo Mịn",
                "Kỹ thuật hầm chậm chuẩn khách sạn biến thớ sườn bò mềm tan tự nhiên, thơm sâu hương thảo mộc.",
                [
                    new("Bone-in beef short ribs", "Sườn bò có xương cắt khúc", 1200m, "g", 42m, "oz", true),
                    new("Full-bodied red wine", "Rượu vang đỏ đậm vị", 375m, "ml", 1.5m, "cups", true),
                    new("Stone-ground yellow polenta", "Bột ngô Ý polenta xay thô", 200m, "g", 1.2m, "cups", true)
                ],
                new[]
                {
                    ("Brown short ribs deeply on all sides in a Dutch oven.", "Áp chảo sườn bò vàng đều các mặt trong nồi gang dày.", 600),
                    ("Braise covered with aromatics and red wine at 150°C for 2.5 hours.", "Hầm kín cùng rau củ thơm và vang đỏ ở 150°C trong 2,5 giờ.", 1800)
                }),

            BuildRecipe(
                "herb-crusted-salmon-lemon-caper", catNonVeg.Id, chefJames.Id, "/uploads/seed/recipe-salmon-lemon.jpg", 2, true, now.AddDays(-8), 260,
                "Herb-Crusted Pan Salmon with Warm Lemon Caper Butter",
                "Crisp blistered salmon skin paired with a 3-minute brown butter, caper, and parsley emulsion.",
                "Cá Hồi Áp Chảo Thảo Mộc Sốt Bơ Chanh Nụ Bạch Hoa",
                "Da cá hồi giòn rụm hòa quyện sốt bơ nâu chanh vàng và nụ bạch hoa làm xong chỉ trong 3 phút.",
                [
                    new("Skin-on salmon fillets", "Phi lê cá hồi còn da", 360m, "g", 12.7m, "oz", true),
                    new("Unsalted butter & drained capers", "Bơ lạt & nụ bạch hoa ráo nước", 45m, "g", 3m, "tbsp", true)
                ],
                new[]
                {
                    ("Sear salmon skin-side down pressing gently for 5 minutes until crisp.", "Áp chảo cá hồi úp mặt da, ấn nhẹ 5 phút cho da giòn phẳng.", 300),
                    ("Swirl butter, capers, and lemon juice in the pan and baste the fillets.", "Đánh tan bơ, nụ bạch hoa và nước chanh ngay trong chảo rồi rưới lên cá.", 180)
                }),

            BuildRecipe(
                "wild-mushroom-truffle-tagliatelle", catItalian.Id, chefJames.Id, "/uploads/seed/recipe-mushroom-tagliatelle.jpg", 4, false, now.AddDays(-9), 289,
                "Wild Porcini & Thyme Egg Tagliatelle",
                "Rehydrating dried porcini gives instant umami depth that rivals a three-hour restaurant mushroom stock.",
                "Mì Trứng Tagliatelle Nấm Rừng Porcini & Xạ Hương",
                "Ngâm nở nấm porcini khô tạo vị ngọt umami đậm đà tương đương nước dùng nấm ninh nhiều giờ.",
                [
                    new("Fresh egg tagliatelle", "Mì trứng tươi tagliatelle", 400m, "g", 14m, "oz", true),
                    new("Mixed cremini & soaked porcini mushrooms", "Nấm nâu & nấm porcini ngâm nở", 350m, "g", 12m, "oz", true)
                ],
                new[]
                {
                    ("Sauté mushrooms undisturbed until golden before adding garlic and thyme.", "Xào nấm lửa lớn không đảo liên tục đến khi vàng cạnh rồi mới thêm tỏi và xạ hương.", 420),
                    ("Emulsify al dente tagliatelle with mushroom soaking liquid and butter.", "Trộn mì chín vừa cùng nước ngâm nấm lọc trong và bơ lạt.", 240)
                }),

            BuildRecipe(
                "heirloom-tomato-burrata-tartine", catVeg.Id, chefJames.Id, "/uploads/seed/recipe-tomato-tartine.jpg", 2, true, now.AddDays(-10), 192,
                "Heirloom Tomato, Whipped Burrata & Basil Oil Tartine",
                "Salt sliced tomatoes ten minutes ahead on a wire rack so your toasted sourdough stays crisp to the last bite.",
                "Bánh Mì Nướng Sourdough Cà Chua Cổ Điển & Phô Mai Burrata",
                "Rắc muối cà chua trên rây 10 phút trước khi xếp lên bánh để lát sourdough giữ trọn độ giòn.",
                [
                    new("Country sourdough slices", "Bánh mì sourdough cắt dày", 160m, "g", 2m, "slices", true),
                    new("Fresh burrata ball & heirloom tomatoes", "Phô mai burrata tươi & cà chua chín", 250m, "g", 8.8m, "oz", true)
                ],
                new[]
                {
                    ("Grill sourdough brushed with olive oil until charred at the edges.", "Nướng bánh mì phết dầu ô-liu đến khi cạnh hơi xém thơm.", 180),
                    ("Tear burrata over warm bread, layer salted tomatoes, and finish with basil oil.", "Xé burrata lên bánh ấm, xếp cà chua và rưới dầu húng quế.", 0)
                }),

            BuildRecipe(
                "spiced-hibiscus-pomegranate-cooler", catJuices.Id, chefJames.Id, "/uploads/seed/recipe-hibiscus-cooler.jpg", 4, true, now.AddDays(-11), 164,
                "Spiced Hibiscus, Pomegranate & Mint Hotel Cooler",
                "Ruby-red cold-steeped hibiscus infusion balanced with tart pomegranate juice and bruised garden mint.",
                "Trà Hoa Bụp Giấm, Lựu Đỏ & Bạc Hà Ướp Lạnh",
                "Hoa bụp giấm ủ lạnh đỏ thẫm kết hợp nước ép lựu tươi thanh mát và lá bạc hà đập nhẹ.",
                [
                    new("Dried hibiscus petals", "Cánh hoa bụp giấm khô", 25m, "g", 0.9m, "oz", true),
                    new("Cold-pressed pomegranate juice", "Nước ép lựu tươi nguyên chất", 300m, "ml", 1.25m, "cups", true)
                ],
                new[]
                {
                    ("Steep hibiscus with cardamom pod in hot water 8 minutes, strain and chill.", "Ủ hoa bụp giấm cùng thảo quả 8 phút, lọc sạch và làm lạnh sâu.", 480),
                    ("Combine with pomegranate juice and pour over crushed ice with mint.", "Hòa cùng nước ép lựu tươi, rót ra ly đá bào kèm nhánh bạc hà.", 0)
                }),

            BuildRecipe(
                "crispy-lemongrass-tofu-bowls", catVeg.Id, minhAnh.Id, "/uploads/seed/recipe-lemongrass-tofu.jpg", 2, true, now.AddDays(-12), 140,
                "Crispy Lemongrass Roasted Tofu & Sesame Rice Bowls",
                "Community favorite by Minh Anh: pressed firm tofu tossed in cornstarch and fragrant minced lemongrass.",
                "Đậu Hũ Sả Mè Rang Chiên Giòn Ăn Kèm Cơm Nóng",
                "Công thức cộng đồng của Minh Anh: đậu hũ ép ráo áo mỏng bột bắp rang cùng sả băm thơm lừng.",
                [
                    new("Extra-firm tofu, pressed", "Đậu hũ chắc ép ráo nước", 350m, "g", 12m, "oz", true),
                    new("Finely minced lemongrass stalks", "Sả tươi băm thật mịn", 40m, "g", 3m, "tbsp", true)
                ],
                new[]
                {
                    ("Toss cubed tofu with cornstarch and roast at 210°C until golden.", "Áo đều đậu hũ với bột bắp rồi nướng 210°C đến khi vàng giòn.", 900),
                    ("Flash-fry lemongrass with tamari glaze and toss with hot tofu.", "Phi thơm sả cùng sốt tương tamari rồi đảo nhanh tay với đậu hũ nóng.", 180)
                }),

            BuildRecipe(
                "black-truffle-cacio-e-pepe", catItalian.Id, chefJames.Id, "/uploads/seed/recipe-cacio-e-pepe.jpg", 2, false, now.AddDays(-13), 334,
                "Silky Pecorino & Toasted Kampot Pepper Cacio e Pepe",
                "The hotel secret against clumpy cheese: build a cool Pecorino paste off-heat before whisking in starchy water.",
                "Mì Ý Phô Mai Pecorino & Tiêu Đen Kampot Rang Thơm",
                "Bí quyết bếp khách sạn giúp sốt không vón cục: đánh mịn hỗn hợp phô mai nguội trước khi hòa nước luộc mì.",
                [
                    new("Tonnarelli or thick spaghetti", "Mì sợi dày tonnarelli hoặc spaghetti", 220m, "g", 7.8m, "oz", true),
                    new("Finely grated Pecorino Romano", "Phô mai Pecorino Romano bào siêu mịn", 90m, "g", 1m, "cup", true)
                ],
                new[]
                {
                    ("Toast cracked Kampot pepper in a dry skillet until aromatic.", "Rang tiêu đen Kampot giã dập trên chảo khô cho dậy mùi.", 120),
                    ("Whisk Pecorino paste into al dente pasta off-heat until glossy.", "Tắt bếp rồi trộn hỗn hợp phô mai vào mì nóng đến khi bóng mượt.", 180)
                }),

            BuildRecipe(
                "golden-turmeric-pineapple-elixir", catJuices.Id, chefJames.Id, "/uploads/seed/recipe-pineapple-elixir.jpg", 2, false, now.AddDays(-14), 198,
                "Charred Pineapple, Fresh Turmeric & Black Pepper Elixir",
                "A pinch of cracked black pepper unlocks curcumin absorption while dry-searing pineapple deepens sweetness.",
                "Nước Ép Dứa Áp Chảo, Nghệ Tươi & Tiêu Đen Khai Vị",
                "Một chút tiêu đen giúp hấp thu tinh chất nghệ tươi trong khi áp chảo dứa tạo vị ngọt thơm sâu.",
                [
                    new("Fresh sweet pineapple rings", "Khoanh dứa chín ngọt", 400m, "g", 14m, "oz", true),
                    new("Fresh turmeric root, peeled", "Củ nghệ tươi gọt vỏ", 12m, "g", 0.4m, "oz", true)
                ],
                new[]
                {
                    ("Dry-sear pineapple rings 2 minutes per side until caramelized.", "Áp chảo khô khoanh dứa 2 phút mỗi mặt đến khi xém vàng.", 240),
                    ("Cold-press with turmeric and finish with cracked pepper and lime.", "Ép lạnh cùng nghệ tươi rồi thêm chút tiêu đen và nước cốt chanh.", 0)
                })
        };

        db.Recipes.AddRange(recipes);
        await db.SaveChangesAsync();

        // 6. Seed 6 Cooking Tips (Chef James Free + Members-Only, Minh Anh EN/VI & VI-only, Marco Bellini for Ownership test)
        var tips = new List<Tip>
        {
            BuildTip("salting-onions-early", chefJames.Id, "/uploads/seed/tip-salting-onions.jpg", true, now.AddDays(-1),
                "Why Salting Onions Early Changes Your Entire Sauce",
                "Most home cooks wait until the end of sweating aromatics to add salt. In hotel prep, we pinch kosher salt into diced onions the moment they hit warm olive oil. Osmosis draws cell water out evenly so onions soften in 6 minutes instead of 14 without burning their edges.",
                "Vì Sao Nêm Muối Lúc Xào Hành Lại Thay Đổi Cả Nồi Sốt",
                "Đa số người nấu tại nhà đợi đến cuối mới nêm muối. Trong bếp khách sạn, chúng tôi rắc một nhúm muối ngay khi hành chạm dầu ô-liu ấm. Hiện tượng thẩm thấu giúp hành tiết nước đều và mềm ngọt chỉ trong 6 phút thay vì 14 phút mà không bị khét rìa."),

            BuildTip("cold-towel-cutting-board-trick", chefJames.Id, "/uploads/seed/tip-cutting-board.jpg", true, now.AddDays(-2),
                "The Damp-Towel Trick for Zero-Slip Cutting Boards",
                "Placing a folded damp kitchen towel flat under a wooden cutting board eliminates rocking on smooth stone counters, doubles knife precision, and cuts wrist fatigue in half during long prep sessions.",
                "Mẹo Khăn Ẩm Cố Định Thớt Khi Thái Nhanh",
                "Đặt một chiếc khăn bếp ẩm gấp phẳng dưới đáy thớt gỗ giúp triệt tiêu hoàn toàn độ trượt trên mặt đá bếp, tăng độ chính xác đường dao và giảm một nửa mỏi cổ tay."),

            BuildTip("hotel-clarified-stock-raft", chefJames.Id, "/uploads/seed/tip-clarified-stock.jpg", false, now.AddDays(-3),
                "Restaurant Clarified Stock Using Egg-White Rafts",
                "To turn cloudy homemade poultry or vegetable stock into crystal-clear five-star consommé, whisk cold whipped egg whites with finely brunoised mirepoix into cool stock, then heat slowly without stirring once a raft forms. Simmer gently for 45 minutes and ladle carefully through a damp muslin cloth.",
                "Kỹ Thuật Làm Nước Dùng Trong Vắt Chuẩn 5 Sao Bằng Lòng Trắng Trứng",
                "Để biến nồi nước dùng hơi đục thành nước súp consommé trong veo chuẩn khách sạn 5 sao, hãy đánh lòng trắng trứng với rau củ băm nhỏ cho vào nồi nước dùng nguội rồi đun lửa nhỏ không khuấy khi mảng trứng nổi lên. Hầm liu riu 45 phút rồi múc nhẹ qua khăn vải ẩm."),

            BuildTip("freezing-herb-cubes-olive-oil", minhAnh.Id, "/uploads/seed/tip-herbs-olive-oil.jpg", true, now.AddDays(-4),
                "Freezing Fresh Herb Cubes in Extra-Virgin Olive Oil",
                "Instead of letting half a bunch of rosemary, thyme, or basil wilt in the crisper drawer, finely chop the leaves, pack them into an ice-cube tray, and top with good olive oil. Drop one frozen herb cube directly into a hot skillet whenever you start a sauce.",
                "Cấp Đông Viên Thảo Mộc Tươi Trong Dầu Ô-Liu Nguyên Chất",
                "Thay vì để héo phần hương thảo, xạ hương hay húng quế còn dư trong tủ mát, hãy băm nhỏ lá, xếp vào khay đá rồi đổ ngập dầu ô-liu. Mỗi lần nấu sốt chỉ cần thả thẳng một viên vào chảo nóng."),

            BuildTip("bao-quan-gung-sa-tuoi-tu-mat", minhAnh.Id, "/uploads/seed/tip-fresh-ginger.jpg", true, now.AddDays(-5),
                null, null, // Intentionally VI-only to demonstrate Bilingual Fallback Badge!
                "Mẹo Bảo Quản Gừng Tươi & Sả Giữ Trọn Tinh Dầu Trong Tủ Mát",
                "Bọc kín gừng nguyên vỏ trong khăn giấy khô rồi đặt vào túi zip hút nhẹ không khí ở ngăn rau củ giúp gừng giữ nguyên độ mọng và tinh dầu thơm suốt 3 tuần mà không bị mốc hay héo khô."),

            BuildTip("pasta-water-emulsion-secret", marco.Id, "/uploads/seed/recipe-cacio-e-pepe.jpg", true, now.AddDays(-6),
                "Save One Mug of Starchy Pasta Water Before Draining",
                "Always boil pasta in slightly less water than usual so the starch concentration climbs higher. Scooping one mug of cloudy cooking water right before draining lets you bind olive oil, butter, and aged cheese into a glossy restaurant emulsion without adding heavy cream.",
                "Luôn Giữ Lại Một Cốc Nước Luộc Mì Giàu Tinh Bột",
                "Hãy luộc mì trong lượng nước vừa phải để tinh bột đậm đặc hơn. Múc lại một cốc nước luộc mì ngay trước khi vớt sẽ giúp bạn hòa quyện dầu ô-liu, bơ và phô mai thành lớp sốt bóng mượt chuẩn nhà hàng mà không cần kem béo.")
        };

        db.Tips.AddRange(tips);
        await db.SaveChangesAsync();

        // 7. Seed 4 Contests (Reviewing, Open, Upcoming, Announced x2) — set Creator navigation explicitly!
        var contestReviewing = new Contest
        {
            EntryType = "Recipe",
            Status = "Reviewing",
            SubmissionStartAt = now.AddDays(-20),
            SubmissionEndAt = now.AddDays(-1),
            CreatedBy = chefJames.Id,
            Creator = chefJames,
            Translations = new List<ContestTranslation>
            {
                new()
                {
                    LangCode = "en",
                    Title = "Summer Citrus & Herb Juice Showcase",
                    Description = "Create an unforgettable cold-pressed juice or zero-proof hotel cooler highlighting fresh citrus and garden herbs. Open to both Guests and Members.",
                    PrizeInfo = "Signed Cookbook + 1-Year Membership ($100) + Weekend Masterclass Seat"
                },
                new()
                {
                    LangCode = "vi",
                    Title = "Sáng Tạo Nước Ép Cam Chanh & Thảo Mộc Mùa Hè",
                    Description = "Sáng tạo công thức nước ép lạnh hoặc đồ uống khai vị chuẩn khách sạn từ cam chanh tươi và thảo mộc vườn. Mở rộng cho cả Khách lẫn Thành viên.",
                    PrizeInfo = "Sách có chữ ký Chef James + Thẻ thành viên 1 năm ($100) + Suất học cuối tuần"
                }
            }
        };

        var contestOpen = new Contest
        {
            EntryType = "Recipe",
            Status = "Open",
            SubmissionStartAt = now.AddDays(-3),
            SubmissionEndAt = now.AddDays(5),
            CreatedBy = chefJames.Id,
            Creator = chefJames,
            Translations = new List<ContestTranslation>
            {
                new()
                {
                    LangCode = "en",
                    Title = "\"15-Minute Weeknight Comfort\" Recipe & Tip Challenge",
                    Description = "Open to ALL cooks—both registered members and non-registered guests. Submit an original quick weeknight recipe or prep tip.",
                    PrizeInfo = "Signed Cookbook + 1-Year Membership ($100 value)"
                },
                new()
                {
                    LangCode = "vi",
                    Title = "Thử Thách \"Món Ngon Ấm Bụng Trong 15 Phút\"",
                    Description = "Mở rộng cho cả thành viên lẫn khách chưa đăng ký. Gửi công thức hoặc mẹo chuẩn bị bữa tối nhanh dưới 15 phút.",
                    PrizeInfo = "Sách có chữ ký Chef James + Thẻ thành viên 1 năm ($100)"
                }
            }
        };

        var contestUpcoming = new Contest
        {
            EntryType = "Tip",
            Status = "Upcoming",
            SubmissionStartAt = now.AddDays(7),
            SubmissionEndAt = now.AddDays(21),
            CreatedBy = chefJames.Id,
            Creator = chefJames,
            Translations = new List<ContestTranslation>
            {
                new()
                {
                    LangCode = "en",
                    Title = "Smart Knife Skills & Sauce Shortcuts Challenge",
                    Description = "Share your sharpest home-kitchen technique that saves time without compromising flavor.",
                    PrizeInfo = "Japanese Petty Knife + 1-Year Membership ($100)"
                },
                new()
                {
                    LangCode = "vi",
                    Title = "Thử Thách Kỹ Năng Dao & Mẹo Rút Ngắn Thời Gian Nấu Sốt",
                    Description = "Chia sẻ mẹo bếp thông minh nhất của bạn giúp tiết kiệm thời gian mà vẫn giữ trọn hương vị.",
                    PrizeInfo = "Dao bếp Nhật cao cấp + Thẻ thành viên 1 năm ($100)"
                }
            }
        };

        var contestAnnounced1 = new Contest
        {
            EntryType = "Recipe",
            Status = "Announced",
            SubmissionStartAt = now.AddDays(-65),
            SubmissionEndAt = now.AddDays(-45),
            CreatedBy = chefJames.Id,
            Creator = chefJames,
            Translations = new List<ContestTranslation>
            {
                new()
                {
                    LangCode = "en",
                    Title = "Autumn Roasted Vegetable Mains",
                    Description = "Celebrate seasonal roots, squash, and cauliflower elevated with bold hotel sauces.",
                    PrizeInfo = "Signed Book + Weekend Pasta Masterclass"
                },
                new()
                {
                    LangCode = "vi",
                    Title = "Món Chính Rau Củ Nướng Mùa Thu",
                    Description = "Tôn vinh các loại củ quả theo mùa được nâng tầm bằng kỹ thuật áp chảo và sốt thủ công.",
                    PrizeInfo = "Sách ký tặng + Lớp học Mì Tươi cuối tuần"
                }
            }
        };

        var contestAnnounced2 = new Contest
        {
            EntryType = "Tip",
            Status = "Announced",
            SubmissionStartAt = now.AddDays(-110),
            SubmissionEndAt = now.AddDays(-90),
            CreatedBy = chefJames.Id,
            Creator = chefJames,
            Translations = new List<ContestTranslation>
            {
                new()
                {
                    LangCode = "en",
                    Title = "Zero-Waste Kitchen Prep Tips",
                    Description = "Turn herb stems, citrus peels, and vegetable trimmings into flavorful kitchen staples.",
                    PrizeInfo = "1-Year Membership ($100 value)"
                },
                new()
                {
                    LangCode = "vi",
                    Title = "Mẹo Bếp Không Lãng Phí Thực Phẩm",
                    Description = "Biến cuống thảo mộc, vỏ cam chanh và phần rau củ dư thành nguyên liệu tạo hương vị tuyệt hảo.",
                    PrizeInfo = "Thẻ thành viên 1 năm ($100)"
                }
            }
        };

        db.Contests.AddRange(contestReviewing, contestOpen, contestUpcoming, contestAnnounced1, contestAnnounced2);
        await db.SaveChangesAsync();

        // 8. Seed Contest Entries (Guest & Member)
        var entryReview1 = new ContestEntry
        {
            ContestId = contestReviewing.Id,
            UserId = null, // Guest entrant
            GuestName = "Linh Nguyen",
            GuestEmail = "linh.cook@example.com",
            GuestPhone = "+84 912 345 678",
            Title = "Charred Pineapple, Mint & Lemongrass Cooler",
            IngredientsJson = "[\"400 g fresh pineapple rings\",\"2 bruised lemongrass stalks\",\"10 fresh mint leaves\",\"2 tbsp lime juice\"]",
            StepsJson = "[\"Dry-sear pineapple rings on hot cast iron 3 mins per side.\",\"Cold-press seared pineapple with bruised lemongrass.\",\"Finish over clear ice with lime and clapped mint.\"]",
            ImageUrl = "/uploads/seed/recipe-pineapple-elixir.jpg",
            TasteScore = 9,
            CreativityScore = 10,
            PresentationScore = 9,
            ChefJudgeNotes = "Remarkable smoky depth from caramelizing the pineapple before pressing.",
            IsWinner = false,
            SubmittedAt = now.AddDays(-4)
        };

        var entryReview2 = new ContestEntry
        {
            ContestId = contestReviewing.Id,
            UserId = marco.Id,
            Title = "Blood Orange & Fresh Thyme Shrub",
            IngredientsJson = "[\"4 blood oranges\",\"4 sprigs fresh thyme\",\"30 ml apple cider vinegar\",\"20 g raw cane sugar\"]",
            StepsJson = "[\"Macerate orange zest and thyme with sugar overnight.\",\"Press juice, stir in vinegar, and chill before topping with soda.\"]",
            ImageUrl = "/uploads/seed/entry-blood-orange.jpg",
            TasteScore = 8,
            CreativityScore = 9,
            PresentationScore = 8,
            ChefJudgeNotes = "Vibrant acidity and crisp herbaceous nose.",
            IsWinner = false,
            SubmittedAt = now.AddDays(-5)
        };

        var entryReview3 = new ContestEntry
        {
            ContestId = contestReviewing.Id,
            UserId = null,
            GuestName = "Ananya Rao",
            GuestEmail = "ananya.kitchen@example.com",
            GuestPhone = "+84 903 778 899",
            Title = "Toasted Coriander Watermelon Cooler",
            IngredientsJson = "[\"500 g chilled watermelon\",\"1 tsp toasted coriander seeds\",\"1 lime\",\"Pinch of flaky sea salt\"]",
            StepsJson = "[\"Infuse simple syrup with lightly crushed toasted coriander seeds.\",\"Blend and fine-strain watermelon with lime and syrup.\"]",
            ImageUrl = "/uploads/seed/entry-watermelon-cooler.jpg",
            IsWinner = false,
            SubmittedAt = now.AddDays(-3)
        };

        var entryOpen1 = new ContestEntry
        {
            ContestId = contestOpen.Id,
            UserId = null,
            GuestName = "David Pham",
            GuestEmail = "david@example.com",
            GuestPhone = "+84 901 223 344",
            Title = "15-Min Garlic Chili Udon with Soft Egg",
            IngredientsJson = "[\"200 g fresh udon\",\"2 tbsp chili crisp\",\"3 garlic cloves\",\"1 soft-boiled egg\"]",
            StepsJson = "[\"Boil udon 3 minutes.\",\"Temper sliced garlic in neutral oil 90 seconds.\",\"Toss noodles with soy and chili crisp; top with soft egg.\"]",
            ImageUrl = "/uploads/seed/entry-chili-noodles.jpg",
            SubmittedAt = now.AddDays(-1)
        };

        var entryOpen2 = new ContestEntry
        {
            ContestId = contestOpen.Id,
            UserId = minhAnh.Id,
            Title = "Brown Butter Sage Gnocchi in 12 Minutes",
            IngredientsJson = "[\"350 g fresh potato gnocchi\",\"40 g unsalted butter\",\"8 fresh sage leaves\",\"30 g Parmigiano\"]",
            StepsJson = "[\"Pan-sear gnocchi directly in browned butter until golden pillows form.\",\"Crisp sage leaves and finish with lemon zest.\"]",
            ImageUrl = "/uploads/seed/entry-sage-gnocchi.jpg",
            SubmittedAt = now.AddHours(-14)
        };

        var entryWin1 = new ContestEntry
        {
            ContestId = contestAnnounced1.Id,
            UserId = marco.Id,
            Title = "Caramelized Honey-Thyme Honeynut Squash with Hazelnuts",
            IngredientsJson = "[\"2 honeynut squash\",\"50 g toasted Piedmont hazelnuts\",\"30 ml wildflower honey\",\"Fresh thyme\"]",
            StepsJson = "[\"Roast halved squash cut-side down at 210°C until jammy.\",\"Glaze with warm thyme honey and finish with crushed hazelnuts.\"]",
            ImageUrl = "/uploads/seed/entry-roasted-squash.jpg",
            TasteScore = 10,
            CreativityScore = 9,
            PresentationScore = 9,
            ChefJudgeNotes = "Masterful caramelization and balanced crunch.",
            IsWinner = true,
            SubmittedAt = now.AddDays(-50)
        };

        var entryWin2 = new ContestEntry
        {
            ContestId = contestAnnounced2.Id,
            UserId = null,
            GuestName = "Thanh Tam Tran",
            GuestEmail = "thanhtam@example.com",
            GuestPhone = "+84 988 123 456",
            Title = "Roasted Onion-Skin & Herb Stem Umami Broth Powder",
            TipContent = "Dehydrate washed onion skins, mushroom stems, and parsley stalks at 90°C for 90 minutes, then blitz with flaky sea salt into a shelf-stable instant umami seasoning.",
            ImageUrl = "/uploads/seed/entry-umami-powder.jpg",
            TasteScore = 9,
            CreativityScore = 10,
            PresentationScore = 8,
            ChefJudgeNotes = "Brilliant zero-waste technique every home cook can apply immediately.",
            IsWinner = true,
            SubmittedAt = now.AddDays(-95)
        };

        db.ContestEntries.AddRange(entryReview1, entryReview2, entryReview3, entryOpen1, entryOpen2, entryWin1, entryWin2);
        await db.SaveChangesAsync();

        // 9. Seed Published Announcements (Hall of Fame)
        var announcement1 = new Announcement
        {
            ContestId = contestAnnounced1.Id,
            WinnerEntryId = entryWin1.Id,
            PublishedAt = now.AddDays(-40),
            Translations = new List<AnnouncementTranslation>
            {
                new()
                {
                    LangCode = "en",
                    Headline = "Marco Bellini Wins Autumn Roasted Vegetable Mains",
                    ChefNotes = "Marco's decision to roast honeynut squash cut-side down directly on a preheated baking steel produced restaurant-grade caramelization balanced beautifully by toasted hazelnuts and wildflower honey."
                },
                new()
                {
                    LangCode = "vi",
                    Headline = "Marco Bellini Giành Giải Nhất Món Chính Rau Củ Nướng Mùa Thu",
                    ChefNotes = "Cách bạn Marco nướng úp mặt bí trên khay nóng sẵn đã tạo lớp caramel thơm lừng chuẩn nhà hàng, cân bằng tuyệt vời với hạt phỉ rang giòn và mật ong hoa rừng."
                }
            }
        };

        var announcement2 = new Announcement
        {
            ContestId = contestAnnounced2.Id,
            WinnerEntryId = entryWin2.Id,
            PublishedAt = now.AddDays(-85),
            Translations = new List<AnnouncementTranslation>
            {
                new()
                {
                    LangCode = "en",
                    Headline = "Guest Entrant Thanh Tam Tran Takes First Place in Zero-Waste Tips",
                    ChefNotes = "Out of 52 entries, Thanh Tam's roasted vegetable-trimming umami salt proved that humble kitchen scraps can elevate weeknight soups and stocks effortlessly. Proof that guests shine in every contest."
                },
                new()
                {
                    LangCode = "vi",
                    Headline = "Khách Dự Thi Thanh Tâm Trần Đạt Giải Nhất Mẹo Bếp Không Lãng Phí",
                    ChefNotes = "Vượt qua 52 bài dự thi, cách làm muối umami từ vỏ hành và cuống nấm sấy của bạn Thanh Tâm vừa thiết thực vừa tinh tế, minh chứng rằng mọi đầu bếp tại gia dù chưa đăng ký thành viên đều có thể tỏa sáng."
                }
            }
        };

        db.Announcements.AddRange(announcement1, announcement2);
        await db.SaveChangesAsync();

        await SeedFeedbackIfEmptyAsync(db);
    }

    private static async Task SeedFeedbackIfEmptyAsync(ApplicationDbContext db)
    {
        if (await db.Feedbacks.AnyAsync())
            return;

        var now = DateTime.UtcNow;
        var member = await db.Users.FirstOrDefaultAsync(u => u.Email == "member@jamesthew.com");
        var marco = await db.Users.FirstOrDefaultAsync(u => u.Email == "marco@jamesthew.com");
        var cavatelli = await db.Recipes.FirstOrDefaultAsync(r => r.Slug == "hand-rolled-ricotta-cavatelli");
        var risotto = await db.Recipes.FirstOrDefaultAsync(r => r.Slug == "saffron-risotto-alla-milanese");
        var carrotTonic = await db.Recipes.FirstOrDefaultAsync(r => r.Slug == "roasted-carrot-ginger-orange-tonic");

        var items = new List<Feedback>();

        if (cavatelli != null && member != null)
        {
            items.Add(new Feedback
            {
                TargetType = "Recipe",
                RecipeId = cavatelli.Id,
                UserId = member.Id,
                Rating = 5,
                Comment = "Rolled these with my niece on Sunday morning. Draining the ricotta overnight made the dough effortless to shape.",
                ChefReply = "Overnight draining is the whole trick. Glad your family loved the texture.",
                RepliedAt = now.AddDays(-1),
                CreatedAt = now.AddDays(-2)
            });
        }

        if (cavatelli != null)
        {
            items.Add(new Feedback
            {
                TargetType = "Recipe",
                RecipeId = cavatelli.Id,
                GuestName = "Lan Anh Pham",
                GuestEmail = "lananh.guest@example.com",
                Rating = 4,
                Comment = "Great tomato sauce balance. Took about 5 minutes longer to boil because my dough pillows were thicker.",
                CreatedAt = now.AddDays(-3)
            });
        }

        if (risotto != null && marco != null)
        {
            items.Add(new Feedback
            {
                TargetType = "Recipe",
                RecipeId = risotto.Id,
                UserId = marco.Id,
                Rating = 5,
                Comment = "Steeping the saffron before toasting the Carnaroli gave the exact Milanese aroma and shine.",
                ChefReply = "High praise from Milan. Thank you Marco!",
                RepliedAt = now.AddDays(-2),
                CreatedAt = now.AddDays(-4)
            });
        }

        if (carrotTonic != null)
        {
            items.Add(new Feedback
            {
                TargetType = "Recipe",
                RecipeId = carrotTonic.Id,
                GuestName = "Quang Huy Le",
                GuestEmail = "quanghuy.guest@example.com",
                Rating = 3,
                Comment = "Roasting worked nicely, though I halved the ginger for a milder morning glass.",
                CreatedAt = now.AddDays(-5)
            });
        }

        items.Add(new Feedback
        {
            TargetType = "Site",
            GuestName = "Thu Ha Do",
            GuestEmail = "thuha.guest@example.com",
            Rating = 5,
            Comment = "The bilingual EN/VI toggle and clear step timers make cooking on a phone super practical.",
            CreatedAt = now.AddDays(-2)
        });

        if (member != null)
        {
            items.Add(new Feedback
            {
                TargetType = "Site",
                UserId = member.Id,
                Rating = 4,
                Comment = "Would love a printable grocery checklist export alongside the recipe scaling controls.",
                CreatedAt = now.AddDays(-6)
            });
        }

        if (items.Count > 0)
        {
            db.Feedbacks.AddRange(items);
            await db.SaveChangesAsync();
        }
    }

    private static string HashPassword(string raw)
    {
        var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(raw));
        return Convert.ToHexString(bytes).ToLowerInvariant();
    }

    private static Category CreateCategory(string slug, int order, string nameEn, string nameVi) => new()
    {
        Slug = slug,
        DisplayOrder = order,
        Translations = new List<CategoryTranslation>
        {
            new() { LangCode = "en", Name = nameEn },
            new() { LangCode = "vi", Name = nameVi }
        }
    };

    private sealed record SeedIngredient(
        string En,
        string Vi,
        decimal? QM,
        string? UM,
        decimal? QUs,
        string? UUs,
        bool Scalable);

    private static Recipe BuildRecipe(
        string slug, int categoryId, int authorId, string imageUrl, int baseServings, bool isFree,
        DateTime createdAt, int views,
        string titleEn, string descEn, string titleVi, string descVi,
        SeedIngredient[] ingredients,
        (string En, string Vi, int TimerSec)[] steps)
    {
        var recipe = new Recipe
        {
            Slug = slug,
            CategoryId = categoryId,
            AuthorId = authorId,
            ImageUrl = imageUrl,
            BaseServings = baseServings,
            IsFree = isFree,
            Status = "Published",
            ViewCount = views,
            CreatedAt = createdAt,
            UpdatedAt = createdAt,
            Translations = new List<RecipeTranslation>
            {
                new() { LangCode = "en", Title = titleEn, Description = descEn },
                new() { LangCode = "vi", Title = titleVi, Description = descVi }
            }
        };

        for (var i = 0; i < ingredients.Length; i++)
        {
            var ing = ingredients[i];
            recipe.Ingredients.Add(new RecipeIngredient
            {
                SortOrder = i + 1,
                NameEn = ing.En,
                NameVi = ing.Vi,
                QuantityMetric = ing.QM,
                UnitMetric = ing.UM,
                QuantityUs = ing.QUs,
                UnitUs = ing.UUs,
                IsScalable = ing.Scalable
            });
        }

        for (var i = 0; i < steps.Length; i++)
        {
            var st = steps[i];
            recipe.Steps.Add(new RecipeStep
            {
                StepNumber = i + 1,
                InstructionEn = st.En,
                InstructionVi = st.Vi,
                TimerSeconds = st.TimerSec
            });
        }

        return recipe;
    }

    private static Tip BuildTip(
        string slug, int authorId, string imageUrl, bool isFree, DateTime createdAt,
        string? titleEn, string? contentEn, string? titleVi, string? contentVi)
    {
        var tip = new Tip
        {
            Slug = slug,
            AuthorId = authorId,
            ImageUrl = imageUrl,
            IsFree = isFree,
            Status = "Published",
            CreatedAt = createdAt
        };

        if (!string.IsNullOrWhiteSpace(titleEn) && !string.IsNullOrWhiteSpace(contentEn))
        {
            tip.Translations.Add(new TipTranslation { LangCode = "en", Title = titleEn, Content = contentEn });
        }
        if (!string.IsNullOrWhiteSpace(titleVi) && !string.IsNullOrWhiteSpace(contentVi))
        {
            tip.Translations.Add(new TipTranslation { LangCode = "vi", Title = titleVi, Content = contentVi });
        }

        return tip;
    }
}
