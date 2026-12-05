--[[
Neon Visuals PC • Roblox Studio

Помести содержимое файла в LocalScript в StarterPlayer > StarterPlayerScripts.
Меню открывается клавишей Insert или правым Shift.
За верхнюю панель окно можно тянуть, за нижний правый угол — менять размер.
Профиль можно экспортировать текстом и импортировать обратно.

Вкладка «Мувмент» включает Auto Bhop, JumpBug, EdgeBug, индикаторы, отображение
клавиш, график скорости, Snap Tap, Edge Jump и запись/воспроизведение движения.
Клавиши JumpBug / EdgeBug и Auto Bhop задаются именами Enum.KeyCode или
Enum.UserInputType, например Space, V, B или MouseButton2.

Трассер выстрела теперь создаётся непосредственно по нажатию ПКМ: направление
берётся из текущей камеры, без поиска Tool.Activated, RemoteEvent или игровой
системы выстрела. Для точных координат своего оружия можно явно вызвать событие
NeonVisualEvents.Shot(origin, endpoint, normal).

Вкладка «Оформление» управляет снегом и дождём только поверх меню; погода мира отдельно.
Предметам можно задать атрибуты VisualName и VisualStatus (String), VisualColor
(Color3), VisualHealth, VisualMaxHealth, VisualAmmo и VisualMaxAmmo (Number).
Радар, стрелки и рамки используют до 24 ближайших объектов с тегом VisualItem.
]]
local inputCapabilities = game:GetService("UserInputService")
if not game:GetService("RunService"):IsClient() or not inputCapabilities.KeyboardEnabled or not inputCapabilities.MouseEnabled
    or game:GetService("VRService").VREnabled or game:GetService("GuiService"):IsTenFootInterface() then
    return
end
local localPlayer = game:GetService("Players").LocalPlayer
local playerScripts = localPlayer:WaitForChild("PlayerScripts")
localPlayer:WaitForChild("PlayerGui")
if playerScripts:FindFirstChild("NeonVisualEvents") then return end

-- Settings
local Settings = {}
do
    -- This schema drives both the menu and validation of portable profiles.
    local HttpService = game:GetService("HttpService")
    local function toggle(key, label, default)
        return {key = key, label = label, kind = "toggle", default = default}
    end
    local function slider(key, label, default, low, high, step, unit)
        return {key = key, label = label, kind = "slider", default = default, low = low, high = high, step = step, unit = unit}
    end
    local function choice(key, label, default, options)
        return {key = key, label = label, kind = "choice", default = default, options = options}
    end
    local colors = {{"Ice", "Лёд"}, {"Lilac", "Сирень"}, {"Amber", "Янтарь"}, {"Mint", "Мята"}}
    local sounds = {{"Click","Тик"}, {"Ping","Пинг"}, {"Chord","Два тона"}, {"Glass","Стекло"},
        {"Pop","Капля"}, {"Bell","Колокол"}, {"Metal","Металл"}, {"Wood","Дерево"}, {"Hannah","Hannah / свой"}}
    local keys = {{"Cream","Cream"}, {"Thock","Thock"}, {"Topre","Topre"}, {"Tactile","Tactile"}, {"Scissor","Scissor"}, {"Blue","Clicky"}}
    local function entry(key,label,default,format)
        return {key=key,label=label,default=default or "",kind="entry",format=format}
    end
    function Settings.AssetId(value)
        local str = tostring(value or ""):match("^%s*(.-)%s*$")
        local id = str:match("^(%d+)$") or str:match("^rbxassetid://(%d+)$")
        if not id then
            local host,path = str:match("^https?://([%w.%-]+)(/[^%s]*)$")
            if host=="www.roblox.com" or host=="roblox.com" or host=="create.roblox.com" or host=="assetdelivery.roblox.com" then
                id=path:match("^/library/(%d+)") or path:match("^/catalog/(%d+)") or path:match("^/store/asset/(%d+)") or path:match("[?&]id=(%d+)")
            end
        end
        if id and #id<=20 and id:find("[1-9]") then return "rbxassetid://"..id end
    end

    Settings.Groups = {
        {title = "Движение", controls = {
            toggle("jump", "Кольцо прыжка", true),
            toggle("land", "Волна приземления", true),
            slider("ringScale", "Размер колец", 1, 0.5, 2, 0.1, "×"),
            toggle("runTrail", "Шлейф при беге", true),
            slider("trailLife", "Длина шлейфа", 0.24, 0.08, 0.6, 0.02, " с"),
            toggle("jumpSparks", "Искры при прыжке", true),
            toggle("footsteps", "Светящиеся шаги", false),
            toggle("selfChams", "Силуэт своего персонажа", false),
            toggle("toolChams", "Силуэт предмета в руке", true),
            toggle("halo","Halo над головой",false),
            choice("haloColor","Цвет Halo","Ice",colors),
            slider("haloRadius","Радиус Halo",1.1,0.6,2,0.1,""),
            toggle("keyASMR","Звук клавиш при движении",false),
            choice("keyStyle","Клавиатура","Cream",keys),
            slider("keyVolume","Громкость клавиш",0.18,0,0.65,0.01,"%"),
        }},
        {title = "Предметы", controls = {
            toggle("chams", "Цветной силуэт", true),
            toggle("labels", "ESP с названием", true),
            toggle("distance", "Расстояние на метке", true),
            toggle("throughWalls", "Видимость сквозь стены", true),
            slider("range", "Дальность меток", 180, 20, 400, 10, " studs"),
            slider("fill", "Плотность заливки", 0.25, 0, 0.9, 0.05, "%"),
            choice("itemColor", "Цвет предметов", "Ice", colors),
            choice("boxStyle", "Рамка предмета", "Off", {{"Off", "Выкл."}, {"Corners", "Уголки"}, {"Full", "Контур"}}),
            toggle("status", "Состояние и прочность", true),
            toggle("edgeArrows", "Стрелки за краем экрана", false),
        }},
        {title = "Выстрелы", controls = {
            toggle("tracers", "Трассеры выстрелов · ПКМ", true),
            slider("tracerLife", "Время трассера", 0.22, 0.06, 0.8, 0.02, " с"),
            choice("tracerStyle", "Стиль трассера", "Glow", {{"Glow", "Свечение"}, {"Thin", "Тонкая линия"}, {"Pulse", "Импульс"}}),
            choice("tracerColor", "Цвет трассера", "Ice", colors),
            toggle("projectiles", "Шлейфы летящих снарядов", true),
            toggle("muzzle", "Вспышка выстрела", true),
            toggle("impacts", "Искры при касании поверхности", true),
            choice("impactStyle", "Форма отметки", "Orb", {{"Orb", "Сфера"}, {"Cube", "Куб"}}),
            toggle("paths", "Траектории снарядов", true),
            toggle("areaRings", "Радиусы активных зон", true),
            toggle("areaWarnings", "Предупреждения рядом с зоной", true),
            toggle("shotPulse", "Метка при каждом выстреле", true),
        }},
        {title = "Камера и HUD", controls = {
            toggle("crosshair", "Прицел по центру", false),
            choice("reticleStyle", "Форма прицела", "Cross", {{"Cross", "Крест"}, {"Dot", "Точка"}, {"Ring", "Кольцо"}}),
            slider("reticleSize", "Размер прицела", 1, 0.6, 1.8, 0.1, "×"),
            toggle("radar", "Радар отмеченных предметов", false),
            toggle("performance", "Счётчик кадров", false),
            toggle("customFov", "Своё поле зрения", false),
            slider("fov", "Поле зрения", 75, 40, 110, 1, "°"),
            toggle("thirdPerson", "Камера от третьего лица", false),
            slider("cameraDistance", "Дистанция камеры", 10, 3, 22, 0.5, " studs"),
            slider("viewX", "Модель в руках · вправо", 0, -2, 2, 0.05, ""),
            slider("viewY", "Модель в руках · вверх", 0, -2, 2, 0.05, ""),
            slider("viewZ", "Модель в руках · к камере", 0, -2, 2, 0.05, ""),
        }},
        {title = "Мир / Атмосфера", controls = {
            choice("preset", "Атмосфера мира", "Borealis", {{"Map", "Из карты"}, {"Borealis","Полярное сияние"}, {"Blizzard","Снег и метель"}, {"Cinder","Тлеющий пепел"}, {"Dawn", "Рассвет"}, {"Day", "Ясный день"}, {"Dusk", "Янтарный закат"}, {"Night", "Лунная ночь"}, {"Storm", "Гроза и дождь"}, {"Winter", "Зимняя дымка"}}),
            toggle("customTime", "Своё время суток", false),
            slider("hour", "Время суток", 18.5, 0, 23.75, 0.25, "clock"),
            toggle("manualAir", "Своя дымка и облачность", false),
            slider("haze", "Дымка у горизонта", 1, 0, 5, 0.1, ""),
            slider("cloudCover", "Облачность", 0.45, 0, 1, 0.05, "%"),
            toggle("sunRays", "Солнечные лучи пресета", true),
            toggle("dof", "Глубина резкости", false),
            slider("focus", "Дистанция фокуса", 65, 10, 180, 5, " studs"),
            toggle("bloom", "Свечение ярких объектов", false),
            slider("bloomPower", "Сила свечения", 0.25, 0, 1, 0.05, "%"),
            choice("weather", "Осадки в мире", "Auto", {{"Auto", "По атмосфере мира"}, {"Off", "Выкл."}, {"Rain", "Дождь"}, {"Snow", "Снег"}, {"Embers", "Угли"}, {"Motes", "Пылинки"}}),
            toggle("lightning", "Дальние зарницы в грозу", false),
            slider("density", "Количество частиц", 1.2, 0, 3, 0.1, "%"),
            choice("shader","Цветовой фильтр","Clear",{{"Clear","Чистый"},{"Cinema","Плёнка"},{"Ice","Ледник"},{"Gold","Янтарь"},{"Violet","Сумерки"},{"Noir","Нуар"},{"Pearl","Перламутр"}}),
            slider("shaderMix","Интенсивность фильтра",0.65,0,1,0.05,"%"),
        }},
        {title="Оформление",controls={
            choice("language","Язык интерфейса","English",{{"English","English"},{"Russian","Русский"}}),
            choice("theme","Палитра","Azure",{{"Azure","Лазурь"},{"Mono","Графит"},{"Jade","Нефрит"},{"Amber","Янтарь"},{"Violet","Аметист"},{"Rose","Розовый кварц"},{"Paper","Бумага"},{"Custom","Своя"}}),
            toggle("menuSnow","Снег поверх меню",false),
            toggle("menuRain","Дождь поверх меню",false),
            entry("customBg","Фон · HEX","0A0E14","hex"), entry("customPanel","Панели · HEX","14212C","hex"),
            entry("customAccent","Акцент · HEX","0CB6E9","hex"),
            toggle("uiClick","Звук элементов меню",true),slider("uiVolume","Громкость клика",0.10,0,0.40,0.01,"%"),
        }},
        {title="Мувмент",controls={
            toggle("snapTap","Null Binds (Snap Tap)",false),
            choice("snapMode","Режим Snap Tap","LastInputWins",{{"LastInputWins","Последнее нажатие"},{"Neutral","Нейтрально при двух клавишах"}}),
            toggle("edgeJump","Прыжок с края",false),
            toggle("autoBhop","Автоматический баннихоп",false),
            entry("bhopKey","Клавиша баннихопа","Space",nil),
            toggle("jumpBug","Джампбаг",false),
            slider("jumpBugPower","Сила JB",1,0.5,3,0.1,"×"),
            choice("jumpBugMode","Режим JB","Always",{{"Always","Всегда"},{"Toggle","Переключение"},{"Hold","Удержание"}}),
            entry("jumpBugKey","Клавиша JB","V",nil),
            toggle("edgeBug","Эджбаг",false),
            slider("edgeBugMaxDuration","Макс. длительность EB",2,0.5,5,0.1," с"),
            slider("edgeBugRange","Дальность EB",8,2,20,1," studs"),
            choice("edgeBugMode","Режим EB","Always",{{"Always","Всегда"},{"Toggle","Переключение"},{"Hold","Удержание"}}),
            entry("edgeBugKey","Клавиша EB","B",nil),
            toggle("jbebIndicator","Индикатор JB/EB",true),
            choice("jbColor","Цвет JB","Mint",colors),
            choice("ebColor","Цвет EB","Amber",colors),
            toggle("movementDisplay","Отображение клавиш",false),
            choice("displayColor","Цвет отображения","Ice",colors),
            toggle("speedGraph","График скорости",false),
            toggle("showPeakVelocity","Показывать пиковую скорость",false),
            choice("graphColor","Цвет графика","Ice",colors),
            slider("graphMaxSpeed","Максимум графика",50,10,200,5," studs/s"),
            toggle("moveRecorder","Записывать движение",false),
            slider("recordInterval","Интервал записи",0.10,0.05,0.25,0.01," s"),
        }},
        {title = "Профиль", controls = {}},
    }

    local fields, values = {}, {}
    for _, group in ipairs(Settings.Groups) do
        for _, field in ipairs(group.controls) do
            fields[field.key] = field
            values[field.key] = field.default
        end
    end
    local changed = Instance.new("BindableEvent")
    Settings.Changed = changed.Event

    local function normalize(field, value)
        if field.kind == "toggle" then
            if type(value) == "boolean" then return value end
        elseif field.kind == "choice" then
            for _, option in ipairs(field.options) do
                if value == option[1] then return value end
            end
        elseif field.kind=="entry" then
            if type(value)~="string" then return nil end
            value=value:match("^%s*(.-)%s*$")
            if field.format=="hex" then
                local hex=value:match("^#?(%x%x%x%x%x%x)$")
                return hex and string.upper(hex) or nil
            elseif field.format=="asset" then
                if value=="" then return "" end
                return Settings.AssetId(value)
            end
            if #value <= ((field.format=="frames" or field.format=="lib") and 16000 or 768) then return value end
        elseif type(value) == "number" and value == value and math.abs(value) < math.huge then
            local clamped = math.clamp(value, field.low, field.high)
            local steps = math.floor((clamped - field.low) / field.step + 0.5)
            return math.floor((field.low + steps * field.step) * 1000 + 0.5) / 1000
        end
        return nil
    end

    function Settings.Get(key) return values[key] end

    function Settings.Set(key, raw)
        local field = fields[key]
        if not field then return false end
        local value = normalize(field, raw)
        if value == nil then return false end
        if values[key] ~= value then
            values[key] = value
            changed:Fire(key, value)
        end
        return true
    end

    -- A text profile can be kept and imported in any place using this kit.
    function Settings.Export()
        return HttpService:JSONEncode({version = 1, settings = values})
    end

    function Settings.Import(text)
        if type(text) ~= "string" or #text > 32768 then return false end
        local ok, profile = pcall(HttpService.JSONDecode, HttpService, text)
        if not ok or type(profile) ~= "table" or profile.version ~= 1 or type(profile.settings) ~= "table" then return false end
        local pending = {}
        for key, raw in pairs(profile.settings) do
            local field = fields[key]
            if field then
                local value = normalize(field, raw)
                if value == nil then return false end
                pending[key] = value
            end
        end
        if next(pending) == nil then return false end
        for key, value in pairs(pending) do Settings.Set(key, value) end
        return true
    end
end

local translations = {
    ["Зона"] = "Zone",
    ["Лёд"] = "Ice",
    ["Сирень"] = "Lilac",
    ["Янтарь"] = "Amber",
    ["Мята"] = "Mint",
    ["Тик"] = "Click",
    ["Пинг"] = "Ping",
    ["Два тона"] = "Two-tone",
    ["Стекло"] = "Glass",
    ["Капля"] = "Pop",
    ["Колокол"] = "Bell",
    ["Металл"] = "Metal",
    ["Дерево"] = "Wood",
    ["Hannah / свой"] = "Hannah / Custom",
    ["Движение"] = "Movement Effects",
    ["Кольцо прыжка"] = "Jump Ring",
    ["Волна приземления"] = "Landing Wave",
    ["Размер колец"] = "Ring Size",
    ["Шлейф при беге"] = "Run Trail",
    ["Длина шлейфа"] = "Trail Lifetime",
    [" с"] = " s",
    ["Искры при прыжке"] = "Jump Sparks",
    ["Светящиеся шаги"] = "Glowing Footsteps",
    ["Силуэт своего персонажа"] = "Self Highlight",
    ["Силуэт предмета в руке"] = "Held Item Highlight",
    ["Halo над головой"] = "Head Halo",
    ["Цвет Halo"] = "Halo Color",
    ["Радиус Halo"] = "Halo Radius",
    ["Звук клавиш при движении"] = "Movement Key Sounds",
    ["Клавиатура"] = "Keyboard",
    ["Громкость клавиш"] = "Key Volume",
    ["Предметы"] = "Items",
    ["Цветной силуэт"] = "Colored Highlight",
    ["ESP с названием"] = "Name Labels",
    ["Расстояние на метке"] = "Distance Label",
    ["Видимость сквозь стены"] = "See Through Walls",
    ["Дальность меток"] = "Label Range",
    ["Плотность заливки"] = "Fill Opacity",
    ["Цвет предметов"] = "Item Color",
    ["Рамка предмета"] = "Item Box",
    ["Выкл."] = "Off",
    ["Уголки"] = "Corners",
    ["Контур"] = "Outline",
    ["Состояние и прочность"] = "Status and Durability",
    ["Стрелки за краем экрана"] = "Off-screen Arrows",
    ["Выстрелы"] = "Shots",
    ["Трассеры выстрелов"] = "Shot Tracers",
    ["Время трассера"] = "Tracer Lifetime",
    ["Стиль трассера"] = "Tracer Style",
    ["Свечение"] = "Glow",
    ["Тонкая линия"] = "Thin Line",
    ["Импульс"] = "Pulse",
    ["Цвет трассера"] = "Tracer Color",
    ["Шлейфы летящих снарядов"] = "Projectile Trails",
    ["Вспышка выстрела"] = "Muzzle Flash",
    ["Искры при касании поверхности"] = "Surface Impact Sparks",
    ["Форма отметки"] = "Marker Shape",
    ["Сфера"] = "Orb",
    ["Куб"] = "Cube",
    ["Траектории снарядов"] = "Projectile Paths",
    ["Радиусы активных зон"] = "Active Area Radius",
    ["Предупреждения рядом с зоной"] = "Area Warnings",
    ["Эффекты стандартного оружия"] = "Default Weapon Effects",
    ["Метка при каждом выстреле"] = "Shot Pulse Marker",
    ["Кольцо"] = "Ring",
    ["Ромб"] = "Diamond",
    ["Точка"] = "Dot",
    ["ID аудиобанка"] = "Audio Bank ID",
    ["Камера и HUD"] = "Camera and HUD",
    ["Прицел по центру"] = "Center Crosshair",
    ["Форма прицела"] = "Crosshair Shape",
    ["Крест"] = "Cross",
    ["Размер прицела"] = "Crosshair Size",
    ["Радар отмеченных предметов"] = "Tracked Item Radar",
    ["Счётчик кадров"] = "FPS Counter",
    ["Своё поле зрения"] = "Custom Field of View",
    ["Поле зрения"] = "Field of View",
    ["Камера от третьего лица"] = "Third-person Camera",
    ["Дистанция камеры"] = "Camera Distance",
    ["Модель в руках · вправо"] = "Viewmodel · Right",
    ["Модель в руках · вверх"] = "Viewmodel · Up",
    ["Модель в руках · к камере"] = "Viewmodel · Forward",
    ["Мир / Атмосфера"] = "World / Atmosphere",
    ["Атмосфера мира"] = "World Atmosphere",
    ["Из карты"] = "Map Default",
    ["Полярное сияние"] = "Aurora",
    ["Снег и метель"] = "Blizzard",
    ["Тлеющий пепел"] = "Cinders",
    ["Рассвет"] = "Dawn",
    ["Ясный день"] = "Clear Day",
    ["Янтарный закат"] = "Amber Sunset",
    ["Лунная ночь"] = "Moonlit Night",
    ["Гроза и дождь"] = "Thunderstorm",
    ["Зимняя дымка"] = "Winter Haze",
    ["Своё время суток"] = "Custom Time of Day",
    ["Время суток"] = "Time of Day",
    ["Своя дымка и облачность"] = "Custom Haze and Clouds",
    ["Дымка у горизонта"] = "Horizon Haze",
    ["Облачность"] = "Cloud Cover",
    ["Солнечные лучи пресета"] = "Preset Sun Rays",
    ["Глубина резкости"] = "Depth of Field",
    ["Дистанция фокуса"] = "Focus Distance",
    ["Свечение ярких объектов"] = "Bloom",
    ["Сила свечения"] = "Bloom Strength",
    ["Осадки в мире"] = "World Precipitation",
    ["По атмосфере мира"] = "Atmosphere-based",
    ["Дождь"] = "Rain",
    ["Снег"] = "Snow",
    ["Угли"] = "Embers",
    ["Пылинки"] = "Motes",
    ["Дальние зарницы в грозу"] = "Distant Storm Flashes",
    ["Количество частиц"] = "Particle Density",
    ["Цветовой фильтр"] = "Color Filter",
    ["Чистый"] = "Neutral",
    ["Плёнка"] = "Film",
    ["Ледник"] = "Glacier",
    ["Сумерки"] = "Twilight",
    ["Нуар"] = "Noir",
    ["Перламутр"] = "Pearl",
    ["Интенсивность фильтра"] = "Filter Strength",
    ["Оформление"] = "Appearance",
    ["Палитра"] = "Theme",
    ["Лазурь"] = "Azure",
    ["Графит"] = "Graphite",
    ["Нефрит"] = "Jade",
    ["Аметист"] = "Amethyst",
    ["Розовый кварц"] = "Rose Quartz",
    ["Бумага"] = "Paper",
    ["Своя"] = "Custom",
    ["Снег поверх меню"] = "Menu Snow",
    ["Дождь поверх меню"] = "Menu Rain",
    ["Фон · HEX"] = "Background · HEX",
    ["Панели · HEX"] = "Panels · HEX",
    ["Акцент · HEX"] = "Accent · HEX",
    ["Звук элементов меню"] = "Menu UI Sounds",
    ["Громкость клика"] = "Click Volume",
    ["Профиль"] = "Profile",
    ["Язык интерфейса"] = "Interface Language",
    ["Русский"] = "Russian",
    ["проверь формат"] = "check the format",
    ["Для банка укажи ID импортированного Neon-AudioBank.wav."] = "Enter the ID of your uploaded Neon-AudioBank.wav asset.",
    ["Встроенные звуки. Для записанного банка нужны таблица cues.json и ID аудиоассета."] = "Built-in sounds. Recorded cues require cues.json and an audio asset ID.",
    ["Загрузка аудиобанка…"] = "Loading audio bank…",
    ["Аудиобанк готов · 28 звуков"] = "Audio bank ready · 28 sounds",
    ["Банк не загружен. Проверь ID, файл и доступ плейса."] = "Bank not loaded. Check the ID, file, and experience permissions.",
    ["ВИЗУАЛЫ"] = "VISUALS",
    ["Сохранить"] = "Save",
    ["123456789  /  ссылка Roblox"] = "123456789 / Roblox URL",
    ["  ·  проверь формат"] = " · check the format",
    ["Код профиля"] = "Profile code",
    ["Экспорт"] = "Export",
    ["Применить"] = "Apply",
    ["Профиль · скопируй код"] = "Profile · copy the code",
    ["Профиль применён"] = "Profile applied",
    ["Проверь код профиля"] = "Check the profile code",
    ["Кольца"] = "Rings",
    ["Шлейфы и модели"] = "Trails and Models",
    ["Подсветка и подпись"] = "Highlights and Labels",
    ["Оформление и указатели"] = "Appearance and Markers",
    ["Трассеры"] = "Tracers",
    ["Снаряды и зоны"] = "Projectiles and Areas",
    ["Прицел и экран"] = "Crosshair and Screen",
    ["Камера и модель в руках"] = "Camera and Viewmodel",
    ["Свет и атмосфера"] = "Lighting and Atmosphere",
    ["Оптика и погода"] = "Optics and Weather",
    ["Акцент и звук"] = "Accent and Sound",
    ["Демо-зона"] = "Demo Area",
    ["Послушать клавиатуру"] = "Preview Keyboard",
    ["Пример выстрела"] = "Shot Preview",
    ["Пример зоны"] = "Area Preview",
    ["Вернуть мир карты"] = "Restore Map Lighting",
    ["Null Binds (Snap Tap)"] = "Null Binds (Snap Tap)",
    ["Готово"] = "Ready",
    ["Запись движения…"] = "Recording movement…",
    ["Записано: "] = "Recorded: ",
    [" точек"] = " samples",
    ["Сначала сделай запись"] = "Record a route first",
    ["Воспроизведение запущено"] = "Playback started",
    ["Воспроизведение завершено"] = "Playback finished",
    ["Запись очищена"] = "Recording cleared",
    ["Воспроизведение остановлено"] = "Playback stopped",
    ["Мувмент"] = "Movement",
    ["Инструменты движения"] = "Movement Tools",
    ["Запись"] = "Recording",
    ["Режим Snap Tap"] = "Snap Tap Mode",
    ["Последнее нажатие"] = "Last Input Wins",
    ["Нейтрально при двух клавишах"] = "Neutral When Both Held",
    ["Записывать движение"] = "Movement Recorder · Record",
    ["Интервал записи"] = "Recorder Sample Interval",
    ["Клавиша баннихопа"] = "Bunnyhop Key",
    ["Джампбаг"] = "JumpBug",
    ["Сила JB"] = "JB Power",
    ["Режим JB"] = "JB Mode",
    ["Клавиша JB"] = "JB Key",
    ["Эджбаг"] = "EdgeBug",
    ["Макс. длительность EB"] = "EB Max Duration",
    ["Дальность EB"] = "EB Range",
    ["Режим EB"] = "EB Mode",
    ["Клавиша EB"] = "EB Key",
    ["Индикатор JB/EB"] = "JB/EB Indicator",
    ["Цвет JB"] = "JB Color",
    ["Цвет EB"] = "EB Color",
    ["Отображение клавиш"] = "Movement Display",
    ["Цвет отображения"] = "Display Color",
    ["График скорости"] = "Speed Graph",
    ["Показывать пиковую скорость"] = "Show Peak Velocity",
    ["Цвет графика"] = "Graph Color",
    ["Максимум графика"] = "Graph Max Speed",
    ["Прыжок с края"] = "Edge Jump",
    ["Автоматический баннихоп"] = "Auto Bunnyhop",
    ["Воспроизвести запись"] = "Play Recording",
    ["Очистить запись"] = "Clear Recording",
    ["Остановить"] = "Stop",
}
local reverseTranslations = {}
for source, translated in pairs(translations) do reverseTranslations[translated] = source end
local function L(value)
    local valueText = tostring(value or "")
    if Settings.Get("language") == "Russian" then
        return reverseTranslations[valueText] or valueText
    end
    local exact = translations[valueText]
    if exact then return exact end
    local leading, rest = valueText:match("^(%s+)(.*)$")
    if leading then return leading .. L(rest) end
    -- Handle dynamic status strings that begin with a translated prefix.
    for source, translated in pairs(translations) do
        if #source > 1 and (source:sub(-1) == " " or source:sub(-1) == "(") and valueText:sub(1, #source) == source then
            return translated .. L(valueText:sub(#source + 1))
        end
    end
    local prefix, suffix = valueText:match("^(.*)(%). Удали ненужное%.)$")
    if suffix then return L(prefix) .. L(suffix) end
    return valueText
end

-- Shared visual primitives
local Shared = {}
do
    Shared.Ice = Color3.fromRGB(180, 235, 255)
    Shared.Cyan = Color3.fromRGB(35, 205, 255)
    Shared.Blue = Color3.fromRGB(70, 125, 255)
    Shared.Gold = Color3.fromRGB(255, 195, 95)
    Shared.Palette = {
        Ice=Shared.Ice, Cyan=Shared.Cyan, Blue=Shared.Blue, Gold=Shared.Gold,
        Lilac=Color3.fromRGB(190,145,255), Amber=Color3.fromRGB(255,190,90), Mint=Color3.fromRGB(100,235,180),
        White=Color3.fromRGB(245,248,255), Red=Color3.fromRGB(255,90,110),
        Green=Color3.fromRGB(90,235,165), Violet=Color3.fromRGB(185,130,255)
    }
    function Shared.tween(object, duration, properties)
        local TweenService = game:GetService("TweenService")
        local tween = TweenService:Create(object, TweenInfo.new(math.max(0.01, duration), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
        tween:Play()
        return tween
    end
    function Shared.anchor(name, position, size)
        local part = Instance.new("Part")
        part.Name = name
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        part.Transparency = 1
        part.Size = size or Vector3.new(0.05,0.05,0.05)
        part.CFrame = CFrame.new(position)
        part.Parent = workspace
        return part
    end
    function Shared.attachment(parent, position)
        local a = Instance.new("Attachment")
        a.Position = position or Vector3.zero
        a.Parent = parent
        return a
    end
    function Shared.trail(parent, a0, a1, lifetime, enabled)
        local left = Shared.attachment(parent, a0)
        local right = Shared.attachment(parent, a1)
        local trail = Instance.new("Trail")
        trail.Attachment0, trail.Attachment1 = left, right
        trail.Lifetime = lifetime
        trail.MinLength = 0.05
        trail.LightEmission = 0.9
        trail.Color = ColorSequence.new(Shared.Cyan, Shared.Ice)
        trail.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,0.12),NumberSequenceKeypoint.new(1,1)})
        trail.WidthScale = NumberSequence.new(0.8,0)
        trail.Enabled = enabled == true
        trail.Parent = parent
        local function remove()
            if trail then trail:Destroy() end
            if left then left:Destroy() end
            if right then right:Destroy() end
        end
        return trail, remove
    end
end

-- Sound bank and built-in previews
local Audio = {}
do
    local SoundService = game:GetService("SoundService")
    local ContentProvider = game:GetService("ContentProvider")
    local cues = {

    }
    local base = {ping="rbxasset://sounds/electronicpingshort.wav", click="rbxasset://sounds/switch.wav"}
    local fallback = {
        Click={"click",1.45,0.83}, Ping={"ping",1.55,0.72}, Chord={"ping",1.20,0.67},
        Glass={"ping",2.23,0.54}, Pop={"ping",0.91,0.62}, Bell={"ping",1.07,0.73},
        Metal={"click",2.05,0.78}, Wood={"click",0.72,0.78},
    }
    local keyPitches={Cream=0.91,Thock=0.64,Topre=0.78,Tactile=1.14,Scissor=1.58,Blue=1.32}
    local groups={key={count=5,volume="keyVolume"},ui={count=2,volume="uiVolume"}}
    local bank, preload, ready, token = nil,nil,false,0
    local keySerial,lastKey,lastClick=0,-1,-1
    Audio.Status="Для банка укажи ID импортированного Neon-AudioBank.wav."

    function Audio.LoadBank()
        token=token+1
        if preload then preload:Destroy(); preload=nil end
        bank=Settings.AssetId(Settings.Get("audioBank")) or Settings.AssetId(script:GetAttribute("AudioBankId"))
        ready=false
        if not bank or not next(cues) then
            Audio.Status="Встроенные звуки. Для записанного банка нужны таблица cues.json и ID аудиоассета."
            return
        end
        local check=Instance.new("Sound")
        check.Name,check.Volume,check.SoundId="NeonBankPreload",0,bank
        check.Parent=SoundService
        preload=check
        local serial=token
        Audio.Status="Загрузка аудиобанка…"
        task.spawn(function()
            local ok=pcall(function() ContentProvider:PreloadAsync({check}) end)
            if serial~=token then return end
            local reference = cues.Hannah and cues.Hannah[2] or 1
            ready=ok and check.IsLoaded and check.TimeLength>=reference-0.08
            Audio.Status=ready and "Аудиобанк готов · 28 звуков" or "Банк не загружен. Проверь ID, файл и доступ плейса."
        end)
    end

    local function voice(channel,asset,speed,gain,region)
        local group=groups[channel]
        local volume=Settings.Get(group.volume)
        if volume<=0 then return end
        group.index=(group.index or 0)%group.count+1
        local v=group[group.index]
        if not v then
            local sound=Instance.new("Sound")
            sound.Name,sound.Parent="Neon_"..channel,SoundService
            v={sound=sound}; group[group.index]=v
            local eq=Instance.new("EqualizerSoundEffect")
            eq.HighGain,eq.MidGain,eq.Parent=channel=="ui" and -13 or -7,-2,sound
        end
        v.gain=gain
        local s=v.sound
        s:Stop()
        s.PlaybackRegionsEnabled=false
        s.SoundId,s.PlaybackSpeed,s.Volume=asset,speed,volume*gain
        if region then
            s.PlaybackRegion=NumberRange.new(region[1],region[2])
            s.PlaybackRegionsEnabled=true
        end
        s.TimePosition=region and region[1] or 0
        s:Play()
    end

    function Audio.Click()
        local t=os.clock()
        if not Settings.Get("uiClick") or t-lastClick<0.04 then return end
        lastClick=t
        if ready then voice("ui",bank,1,0.72,cues.UI) else voice("ui",base.click,1.38,0.52) end
    end
    function Audio.Key(jump,preview)
        if not preview and (not Settings.Get("keyASMR") or playerScripts:GetAttribute("NeonMenuOpen")) then return end
        local t=os.clock()
        if t-lastKey<0.075 then return end
        lastKey=t
        local key=Settings.Get("keyStyle")
        keySerial=keySerial%3+1
        local speed=(jump and 1.1 or 1)*(0.97+math.random()*0.06)
        if ready then voice("key",bank,speed,0.94,cues[key..keySerial])
        else voice("key",base.click,keyPitches[key]*speed,0.65) end
    end
    function Audio.Refresh()
        for channel,g in pairs(groups) do
            for i=1,g.count do
                local v=g[i]
                if v then
                    v.sound.Volume=Settings.Get(g.volume)*v.gain
                    if (channel=="ui" and not Settings.Get("uiClick")) or (channel=="key" and not Settings.Get("keyASMR")) then v.sound:Stop() end
                end
            end
        end
    end
    function Audio.Stop()
        token=token+1
        if preload then preload:Destroy(); preload=nil end
        for _,g in pairs(groups) do
            for i=1,g.count do if g[i] then g[i].sound:Destroy(); g[i]=nil end end
        end
    end
end

-- Particles
local Particles = {}
do
    local Debris = game:GetService("Debris")
    local RunService = game:GetService("RunService")

    -- Emit once from a point, along its optional surface normal.
    function Particles.Burst(position, normal, color, count)
        local amount = math.clamp(math.floor((count or 12) * Settings.Get("density") + 0.5), 0, 64)
        if amount == 0 then return end
        local anchor = Shared.anchor("NeonBurst", position, nil, normal)
        local emitter = Instance.new("ParticleEmitter")
        emitter.Enabled = false
        emitter.Color = ColorSequence.new(Shared.Ice, color or Shared.Cyan)
        emitter.LightEmission = 1
        emitter.LightInfluence = 0
        emitter.Lifetime = NumberRange.new(0.24, 0.46)
        emitter.Speed = NumberRange.new(4, 10)
        emitter.Drag = 4
        emitter.Acceleration = Vector3.new(0, -10, 0)
        emitter.SpreadAngle = Vector2.new(58, 58)
        emitter.Size = NumberSequence.new(0.22, 0)
        emitter.Transparency = NumberSequence.new(0.05, 1)
        emitter.Parent = Shared.attachment(anchor, Vector3.zero)
        emitter:Emit(amount)
        Debris:AddItem(anchor, 0.6)
    end

    local weatherPart, weatherEmitter, followCamera, activeWeather
    local fineEmitter
    local flash
    local rgb = Color3.fromRGB

    -- Find the playable map bounds once when global snowfall is enabled. Snow is emitted
    -- from a fixed, map-sized volume instead of a volume attached to the local camera.
    local function getWorldSnowBounds()
        local minX,minY,minZ=math.huge,math.huge,math.huge
        local maxX,maxY,maxZ=-math.huge,-math.huge,-math.huge
        local players=game:GetService("Players"):GetPlayers()
        local camera=workspace.CurrentCamera
        for _,item in ipairs(workspace:GetDescendants()) do
            if item:IsA("BasePart") and (item.Transparency<0.98 or item.CanCollide)
                and item.Name:sub(1,4)~="Neon" and item.Size.Magnitude<4096
                and (not camera or not item:IsDescendantOf(camera)) then
                local belongsToCharacter=false
                for _,player in ipairs(players) do
                    local character=player.Character
                    if character and item:IsDescendantOf(character) then
                        belongsToCharacter=true
                        break
                    end
                end
                if not belongsToCharacter then
                    local half=item.Size*0.5
                    for _,x in ipairs({-1,1}) do
                        for _,y in ipairs({-1,1}) do
                            for _,z in ipairs({-1,1}) do
                                local point=item.CFrame:PointToWorldSpace(Vector3.new(half.X*x,half.Y*y,half.Z*z))
                                minX,minY,minZ=math.min(minX,point.X),math.min(minY,point.Y),math.min(minZ,point.Z)
                                maxX,maxY,maxZ=math.max(maxX,point.X),math.max(maxY,point.Y),math.max(maxZ,point.Z)
                            end
                        end
                    end
                end
            end
        end
        if minX==math.huge then
            local root=game:GetService("Players").LocalPlayer.Character
                and game:GetService("Players").LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local center=root and root.Position or Vector3.zero
            minX,minZ,maxX,maxZ=center.X-128,center.Z-128,center.X+128,center.Z+128
            minY,maxY=center.Y-8,center.Y+8
        end
        local width=math.clamp(maxX-minX+48,64,2048)
        local depth=math.clamp(maxZ-minZ+48,64,2048)
        local center=Vector3.new((minX+maxX)*0.5,maxY+42,(minZ+maxZ)*0.5)
        return center,Vector3.new(width,2,depth),width*depth
    end

    local weather = {
        -- Global snow uses a stronger downward drift so flakes cross the map instead of hovering near the camera.
        Snow = {rate=112, height=13, fall=true, speed=NumberRange.new(8,13), life=NumberRange.new(7,10), size=0.38, color=rgb(238,247,255), glow=0.48},
        -- Rain is made from thin, fast streaks rather than the thick, short drops of the old preset.
        Rain = {rate=188, height=14, fall=true, speed=NumberRange.new(82,108), life=NumberRange.new(0.34,0.52), size=0.045, color=rgb(177,211,235), glow=0.06},
        Embers = {rate=15, height=-1, speed=NumberRange.new(1,2.5), life=NumberRange.new(2,4), size=0.14, color=rgb(255,151,76), glow=1},
        Motes = {rate=10, height=0, speed=NumberRange.new(0.3,0.8), life=NumberRange.new(3,5), size=0.08, color=rgb(255,225,177), glow=0.65},
    }

    -- Rain and ambient effects use a camera-local volume; snow uses the full static map bounds.
    function Particles.SetWeather(mode)
        mode = mode or "Off"
        local look = weather[mode]
        local preset=Settings.Get("preset")
        local stormScale = preset=="Blizzard" and 1.55 or (preset=="Storm" and 1.28 or 1)
        local spawnPosition,volumeSize,worldArea
        if mode=="Snow" then
            spawnPosition,volumeSize,worldArea=getWorldSnowBounds()
        else
            volumeSize = mode=="Rain" and Vector3.new(64, 9, 64) or Vector3.new(48, 9, 48)
        end
        local rate = look and math.min(mode=="Snow" and 900 or 420,
            look.rate * Settings.Get("density") * stormScale * (mode=="Snow" and math.sqrt(math.max(1,worldArea or 2304)/2304) or 1)) or 0
        if mode == activeWeather then
            if weatherEmitter then weatherEmitter.Rate = rate end
            if fineEmitter then fineEmitter.Rate=rate*(mode=="Rain" and 0.48 or (mode=="Snow" and 0.62 or 0.64)) end
            return
        end
        if followCamera then followCamera:Disconnect() end
        if weatherPart then weatherPart:Destroy() end
        if flash then flash:Destroy(); flash = nil end
        weatherPart, weatherEmitter, fineEmitter, followCamera = nil, nil, nil, nil
        activeWeather = mode
        if not look then return end
        local part = Shared.anchor("NeonWeather", spawnPosition or Vector3.zero, volumeSize)
        weatherPart = part
        local emitter = Instance.new("ParticleEmitter")
        emitter.Enabled = false
        emitter.LockedToPart = false
        emitter.Color = ColorSequence.new(look.color)
        if mode=="Snow" then
            -- Soft round texture prevents square-looking default snow particles.
            emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
            emitter.Shape=Enum.ParticleEmitterShape.Box
            emitter.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
        end
        emitter.EmissionDirection = look.fall and Enum.NormalId.Bottom or Enum.NormalId.Top
        emitter.Acceleration = mode=="Rain" and Vector3.new(2.8,-7,0.8)
            or (look.fall and Vector3.new(1.15,-0.65,0.25) or Vector3.new(0.42,0.35,-0.25))
        emitter.Drag = mode=="Rain" and 0 or (mode=="Snow" and 0.65 or 1.5)
        local spread = mode=="Rain" and 7 or (mode=="Snow" and 28 or 19)
        emitter.SpreadAngle = Vector2.new(spread, spread)
        emitter.Rate = rate
        emitter.Lifetime, emitter.Speed = look.life, look.speed
        if mode == "Rain" then
            emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
            emitter.Squash = NumberSequence.new(7.5)
        else
            emitter.Rotation = NumberRange.new(0, 360)
            emitter.RotSpeed = NumberRange.new(-38, 38)
        end
        local sizeEnd = mode=="Rain" and look.size*0.62 or look.size*0.58
        emitter.Size = NumberSequence.new(look.size, sizeEnd)
        if mode=="Rain" then
            emitter.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.38), NumberSequenceKeypoint.new(0.12, 0.12),
                NumberSequenceKeypoint.new(0.78, 0.22), NumberSequenceKeypoint.new(1, 0.58),
            })
        elseif mode=="Snow" then
            emitter.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.15, 0.02),
                NumberSequenceKeypoint.new(0.82, 0.12), NumberSequenceKeypoint.new(1, 0.4),
            })
        else
            emitter.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.16),
                NumberSequenceKeypoint.new(0.72, 0.28), NumberSequenceKeypoint.new(1, 1),
            })
        end
        emitter.LightEmission = look.glow
        emitter.LightInfluence = mode=="Snow" and 0.12 or 0.28
        emitter.Parent = part
        weatherEmitter = emitter

        local fine=emitter:Clone()
        fine.Name="FineDrift"
        fine.Rate=rate*(mode=="Rain" and 0.48 or 0.62)
        if mode=="Rain" then
            fine.Size=NumberSequence.new(look.size*0.42,look.size*0.24)
            fine.Speed=NumberRange.new(look.speed.Min*0.92,look.speed.Max*1.08)
            fine.Squash=NumberSequence.new(9)
            fine.LightEmission=0.025
            fine.Transparency=NumberSequence.new(0.22,0.52)
        elseif mode=="Snow" then
            fine.Size=NumberSequence.new(look.size*0.72,look.size*0.42)
            fine.Speed=NumberRange.new(look.speed.Min*0.82,look.speed.Max*1.18)
            fine.LightEmission=look.glow*0.8
            fine.Transparency=NumberSequence.new(0.12,0.38)
        else
            fine.Size=NumberSequence.new(look.size*0.43,look.size*0.22)
            fine.Speed=NumberRange.new(look.speed.Min*1.12,look.speed.Max*1.45)
            fine.LightEmission=look.glow*0.75
        end
        fine.Parent=part
        fineEmitter=fine

        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.RespectCanCollide = true
        local sinceRoof, untilFlash, sheltered = 1, 12, false
        local phase,stepAge=0,1
        local function update(dt)
            local camera = workspace.CurrentCamera
            if mode~="Snow" and not camera then
                emitter.Enabled,fine.Enabled = false,false
                return
            end
            local origin = camera and camera.CFrame.Position or part.Position
            -- Snow uses one fixed volume spanning the map; rain and ambient motes remain camera-local.
            if mode~="Snow" then
                part.Position = origin + Vector3.new(0, look.height, 0)
            end
            sinceRoof = sinceRoof + dt
            if look.fall and mode~="Snow" and sinceRoof >= 0.25 then
                sinceRoof = 0
                local character = game:GetService("Players").LocalPlayer.Character
                params.FilterDescendantsInstances = character and {character} or {}
                local roof = workspace:Raycast(origin, Vector3.new(0, 65, 0), params) ~= nil
                if roof and not sheltered then emitter:Clear(); fine:Clear() end
                sheltered = roof
            end
            if mode=="Snow" then sheltered=false end
            emitter.Enabled = not sheltered and emitter.Rate > 0
            fine.Enabled=emitter.Enabled
            phase,stepAge=phase+dt,stepAge+dt
            if stepAge>=0.05 then
                stepAge=0
                local presetNow=Settings.Get("preset")
                local squall=presetNow=="Blizzard" and 1.8 or (presetNow=="Storm" and 1.35 or 0.72)
                local drift=math.sin(phase*.34)*squall
                if mode=="Rain" then
                    local wind=Settings.Get("preset")=="Storm" and 2.1 or 1
                    emitter.Acceleration=Vector3.new(4.5+drift*4.2,-7,math.cos(phase*.3)*2.1)*wind
                    fine.Acceleration=Vector3.new(5.2+drift*4.5,-8,math.cos(phase*.3)*2.5)*wind
                elseif mode=="Snow" then
                    emitter.Acceleration=Vector3.new(1.1+drift*1.6,-0.7,math.cos(phase*.28)*0.45)
                    fine.Acceleration=Vector3.new(1.7+drift*2.2,-0.45,math.cos(phase*.28)*0.65)
                else
                    fine.Acceleration=Vector3.new(2.2+drift*2.8,look.fall and -1.8 or .5,math.cos(phase*.35))
                end
            end
            untilFlash = untilFlash - dt
            if untilFlash <= 0 then
                untilFlash = math.random(13, 22)
                if mode == "Rain" and not sheltered and Settings.Get("preset") == "Storm" and Settings.Get("lightning") then
                    if flash then flash:Destroy() end
                    flash = Instance.new("ColorCorrectionEffect")
                    flash.Name = "NeonDistantFlash"
                    flash.TintColor = rgb(229, 239, 255)
                    flash.Parent = camera
                    Shared.tween(flash, 0.18, {Brightness=0.12})
                    local pulse = flash
                    task.delay(0.20, function()
                        if pulse.Parent then Shared.tween(pulse, 0.78, {Brightness=0}) end
                    end)
                    Debris:AddItem(flash, 1.05)
                end
            end
        end
        update(0)
        followCamera = RunService.Heartbeat:Connect(update)
    end
end

-- Movement
local Movement = {}
do
    local Debris = game:GetService("Debris")

    local function canvas(position, normal, diameter, lifetime)
        local up = (normal and normal.Magnitude > 0.001) and normal.Unit or Vector3.yAxis
        local carrier = Shared.anchor("NeonGroundWave", position + up * 0.045, Vector3.new(diameter, 0.025, diameter), up)
        local gui = Instance.new("SurfaceGui")
        gui.Face = Enum.NormalId.Top
        gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
        gui.CanvasSize = Vector2.new(320, 320)
        gui.LightInfluence = 0
        gui.AlwaysOnTop = false
        gui.Parent = carrier
        Debris:AddItem(carrier, lifetime)
        return gui
    end

    local function band(gui, color, pixels, opacity, extent, life)
        local frame = Instance.new("Frame")
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.Position = UDim2.fromScale(0.5, 0.5)
        frame.Size = UDim2.fromScale(0.16, 0.16)
        frame.BackgroundTransparency = 1
        frame.BorderSizePixel = 0
        frame.Parent = gui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0.5, 0)
        corner.Parent = frame
        local stroke = Instance.new("UIStroke")
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Color = color
        stroke.Thickness = pixels
        stroke.Transparency = 1 - opacity
        stroke.Parent = frame
        Shared.tween(frame, life, {Size = UDim2.fromScale(extent, extent)})
        Shared.tween(stroke, life * 0.7, {Transparency = 1}, life * 0.3)
    end

    function Movement.JumpCircle(position, normal)
        if Settings.Get("jump") then
            local gui = canvas(position, normal, 9 * Settings.Get("ringScale"), 0.75)
            band(gui, Shared.Blue, 9, 0.52, 0.91, 0.63)
            band(gui, Shared.Ice, 2.5, 0.98, 0.91, 0.63)
        end
        if Settings.Get("jumpSparks") then Particles.Burst(position, normal, Shared.Cyan, 7) end
    end

    function Movement.LandingRipple(position, normal)
        if not Settings.Get("land") then return end
        local gui = canvas(position, normal, 12 * Settings.Get("ringScale"), 0.92)
        band(gui, Shared.Cyan, 5, 0.92, 0.92, 0.72)
        task.delay(0.11, function()
            if gui.Parent then band(gui, Shared.Ice, 2.5, 0.85, 0.72, 0.65) end
        end)
    end

    function Movement.RunTrail(root)
        local x, y, z = root.Size.X * 0.23, -root.Size.Y * 0.40, root.Size.Z * 0.5
        return Shared.trail(root, Vector3.new(-x, y, z), Vector3.new(x, y, z), Settings.Get("trailLife"), false)
    end

    -- Bind to one standard R6/R15 character and return its cleanup function.
    function Movement.BindCharacter(character, humanoid, root)
        local trail, removeTrail = Movement.RunTrail(root)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {character}
        params.RespectCanCollide = true
        local state = Enum.HumanoidStateType
        local airborne = humanoid:GetState() == state.Freefall
        local speed = 0
        local modelGlow, toolGlowParts, toolGlowTool, toolGlowAdded, toolGlowRemoving, stepConnection
        toolGlowParts = {}
        local haloHead, haloObjects = nil, {}
        local function clearHalo()
            for _, object in ipairs(haloObjects) do object:Destroy() end
            haloHead,haloObjects=nil,{}
        end
        local function drawHalo()
            clearHalo()
            local head=character:FindFirstChild("Head")
            if not Settings.Get("halo") or not head or not head:IsA("BasePart") then return end
            haloHead=head
            local rad=Settings.Get("haloRadius")*head.Size.X*0.5
            local points={}
            local col=Shared.Palette[Settings.Get("haloColor")]
            for i=1,4 do
                local a=(i-1)*math.pi/2
                local offset=Vector3.new(math.cos(a)*rad,head.Size.Y*0.5+0.48,math.sin(a)*rad)
                local p=Instance.new("Attachment")
                p.Name="NeonHaloPoint"
                p.CFrame=CFrame.fromMatrix(offset,Vector3.new(-math.sin(a),0,math.cos(a)),Vector3.yAxis)
                p.Parent=head
                points[i]=p; table.insert(haloObjects,p)
            end
            for i,p in ipairs(points) do
                for layer=1,2 do
                    local b=Instance.new("Beam")
                    b.Name,b.Attachment0,b.Attachment1="NeonHalo",p,points[i%4+1]
                    b.CurveSize0,b.CurveSize1,b.Segments=0.55228475*rad,0.55228475*rad,12
                    b.Width0,b.Width1=layer==1 and 0.14 or 0.045,layer==1 and 0.14 or 0.045
                    b.Color=ColorSequence.new(layer==1 and col or col:Lerp(Shared.Ice,0.64))
                    b.Transparency=NumberSequence.new(layer==1 and 0.64 or 0.04)
                    b.FaceCamera,b.LightEmission,b.LightInfluence,b.Parent=true,1,0,head
                    table.insert(haloObjects,b)
                end
            end
        end

        local function ground()
            local leg = humanoid.RigType == Enum.HumanoidRigType.R6 and character:FindFirstChild("Left Leg")
            local legHeight = leg and leg:IsA("BasePart") and leg.Size.Y or 0
            local reach = root.Size.Y * 0.5 + humanoid.HipHeight + legHeight + 2.75
            params.CollisionGroup = root.CollisionGroup
            return workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), params)
        end
        local function updateTrail()
            trail.Enabled = Settings.Get("runTrail") and speed >= 10 and humanoid:GetState() == state.Running and humanoid.Health > 0
        end
        local function glow(target, name, color)
            if not target then return nil end
            local outline = Instance.new("Highlight")
            outline.Name = name
            outline.Adornee = target
            outline.DepthMode = Enum.HighlightDepthMode.Occluded
            outline.FillColor = color
            outline.FillTransparency = 0.82
            outline.OutlineColor = color:Lerp(Shared.Ice, 0.4)
            outline.OutlineTransparency = 0.09
            outline.Parent = target
            return outline
        end
        local function clearToolGlow()
            if toolGlowAdded then toolGlowAdded:Disconnect(); toolGlowAdded=nil end
            if toolGlowRemoving then toolGlowRemoving:Disconnect(); toolGlowRemoving=nil end
            for _, highlight in ipairs(toolGlowParts or {}) do
                if highlight and highlight.Parent then highlight:Destroy() end
            end
            toolGlowParts = {}
            toolGlowTool = nil
        end
        local function refreshToolGlow()
            local tool = Settings.Get("toolChams") and character:FindFirstChildOfClass("Tool") or nil
            if tool == toolGlowTool then return end
            clearToolGlow()
            if not tool then return end
            toolGlowTool = tool
            local function addPart(object)
                if not object:IsA("BasePart") then return end
                for _, current in ipairs(toolGlowParts) do
                    if current.Adornee == object then return end
                end
                local highlight = Instance.new("Highlight")
                highlight.Name = "NeonHeldItem"
                highlight.Adornee = object
                highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                highlight.FillColor = Shared.Gold
                highlight.FillTransparency = 0.68
                highlight.OutlineColor = Shared.Ice
                highlight.OutlineTransparency = 0.02
                -- Highlight's Adornee must be a Model or BasePart; Tool itself is not a valid Adornee.
                highlight.Parent = character
                table.insert(toolGlowParts, highlight)
            end
            for _, object in ipairs(tool:GetDescendants()) do addPart(object) end
            toolGlowAdded = tool.DescendantAdded:Connect(addPart)
            toolGlowRemoving = tool.DescendantRemoving:Connect(function(object)
                if not object:IsA("BasePart") then return end
                for index = #toolGlowParts, 1, -1 do
                    local highlight = toolGlowParts[index]
                    if highlight.Adornee == object then
                        highlight:Destroy()
                        table.remove(toolGlowParts, index)
                    end
                end
            end)
        end
        local function refreshGlow()
            if Settings.Get("selfChams") and not modelGlow then
                modelGlow = glow(character, "NeonAvatar", Shared.Cyan)
            elseif not Settings.Get("selfChams") and modelGlow then
                modelGlow:Destroy()
                modelGlow = nil
            end
            refreshToolGlow()
        end
        local function changedEquip(child)
            if child:IsA("Tool") then refreshGlow() end
            if child.Name=="Head" or child==haloHead then drawHalo() end
        end
        local equipped = character.ChildAdded:Connect(changedEquip)
        local unequipped = character.ChildRemoved:Connect(changedEquip)
        local function refreshSteps()
            if stepConnection then stepConnection:Disconnect(); stepConnection = nil end
            if not (Settings.Get("footsteps") or Settings.Get("keyASMR")) then return end
            local lastPos, walked, side = root.Position, 0, 1
            stepConnection = game:GetService("RunService").Heartbeat:Connect(function()
                local pos = root.Position
                local dx, dz = pos.X-lastPos.X, pos.Z-lastPos.Z
                local delta = math.sqrt(dx*dx + dz*dz)
                lastPos = pos
                if humanoid:GetState() ~= state.Running or speed < 2 or delta > 10 then walked = 0; return end
                walked = walked + delta
                if walked < 3 then return end
                walked, side = 0, -side
                if humanoid.MoveDirection.Magnitude>0.02 then Audio.Key(false,false) end
                if not Settings.Get("footsteps") then return end
                local hit = ground()
                if not hit then return end
                local point = hit.Position + root.CFrame.RightVector * (side * root.Size.X * 0.18)
                local gui = canvas(point, hit.Normal, 1.35, 0.63)
                band(gui, Shared.Cyan, 14, 0.72, 0.78, 0.52)
            end)
        end
        refreshGlow()
        drawHalo()
        refreshSteps()
        local changed = humanoid.StateChanged:Connect(function(_, nextState)
            if nextState == state.Jumping then
                local hit = ground()
                if not airborne then
                    Audio.Key(true,false)
                    if hit then Movement.JumpCircle(hit.Position, hit.Normal) end
                end
                airborne = true
            elseif nextState == state.Freefall then
                airborne = true
            elseif nextState == state.Landed or nextState == state.Running then
                if airborne then
                    local hit = ground()
                    if hit then Movement.LandingRipple(hit.Position, hit.Normal) end
                end
                airborne = false
            else
                airborne = false
            end
            updateTrail()
        end)
        local running = humanoid.Running:Connect(function(value)
            speed = value
            updateTrail()
        end)
        local settingsChanged = Settings.Changed:Connect(function(key)
            if key == "runTrail" then updateTrail() end
            if key == "trailLife" then trail.Lifetime = Settings.Get(key) end
            if key == "selfChams" or key == "toolChams" then refreshGlow() end
            if key == "footsteps" or key=="keyASMR" then refreshSteps() end
            if key=="halo" or key=="haloColor" or key=="haloRadius" then drawHalo() end
        end)
        return function()
            changed:Disconnect()
            running:Disconnect()
            settingsChanged:Disconnect()
            equipped:Disconnect()
            unequipped:Disconnect()
            if stepConnection then stepConnection:Disconnect() end
            if modelGlow then modelGlow:Destroy() end
            clearToolGlow()
            clearHalo()
            removeTrail()
        end
    end
end

-- Local visual labels for developer-tagged items in the user's own place.
local Items = {}
do
    local CollectionService = game:GetService("CollectionService")
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local player = Players.LocalPlayer
    local gui, labels, connection, added, removed
    local function adorneeOf(item)
        if item:IsA("BasePart") then return item end
        if item:IsA("Model") then return item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true) end
        return nil
    end
    local function remove(item)
        local label = labels and labels[item]
        if label then label:Destroy(); labels[item] = nil end
    end
    local function add(item)
        if not gui or labels[item] then return end
        local part = adorneeOf(item)
        if not part then return end
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "NeonItemLabel"
        billboard.Adornee = part
        billboard.Size = UDim2.fromOffset(150,42)
        billboard.StudsOffset = Vector3.new(0,2.2,0)
        billboard.AlwaysOnTop = true
        billboard.MaxDistance = 350
        local text = Instance.new("TextLabel")
        text.BackgroundTransparency = 1
        text.Size = UDim2.fromScale(1,1)
        text.Font = Enum.Font.GothamSemibold
        text.TextSize = 12
        text.TextStrokeTransparency = 0.45
        text.TextColor3 = item:GetAttribute("VisualColor") or Color3.fromRGB(105,220,255)
        text.Text = tostring(item:GetAttribute("VisualName") or item.Name)
        text.Parent = billboard
        billboard.Parent = gui
        labels[item] = billboard
    end
    function Items.Start()
        if gui then return end
        gui = Instance.new("Folder")
        gui.Name = "NeonItemVisuals"
        gui.Parent = workspace.CurrentCamera or workspace
        labels = {}
        for _, item in ipairs(CollectionService:GetTagged("VisualItem")) do add(item) end
        added = CollectionService:GetInstanceAddedSignal("VisualItem"):Connect(add)
        removed = CollectionService:GetInstanceRemovedSignal("VisualItem"):Connect(remove)
        -- Item metadata is not frame-critical. Refresh it at 8 Hz instead of
        -- rebuilding every label on every Heartbeat (which can run 60-240 Hz).
        local refreshElapsed = 0
        connection = RunService.Heartbeat:Connect(function(dt)
            if not gui then return end
            refreshElapsed += dt
            if refreshElapsed < 0.125 then return end
            refreshElapsed %= 0.125
            for item, billboard in pairs(labels) do
                if not item.Parent or not billboard.Parent then
                    remove(item)
                else
                    local part = adorneeOf(item)
                    if part and billboard.Adornee ~= part then billboard.Adornee = part end
                    local text = billboard:FindFirstChildOfClass("TextLabel")
                    if text then
                        local name = item:GetAttribute("VisualName") or item.Name
                        local status = item:GetAttribute("VisualStatus")
                        local health = item:GetAttribute("VisualHealth")
                        local nextText = tostring(name)
                            .. (status and ("  ·  " .. tostring(status)) or "")
                            .. (type(health) == "number" and ("  ·  " .. math.floor(health)) or "")
                        if text.Text ~= nextText then text.Text = nextText end
                        local color = item:GetAttribute("VisualColor")
                        if typeof(color) == "Color3" and text.TextColor3 ~= color then
                            text.TextColor3 = color
                        end
                    end
                end
            end
        end)
    end
    function Items.Stop()
        if connection then connection:Disconnect(); connection=nil end
        if added then added:Disconnect(); added=nil end
        if removed then removed:Disconnect(); removed=nil end
        if gui then gui:Destroy(); gui=nil end
        labels=nil
    end
end

-- Combat
local Combat = {}
do
    -- Call these from client-side visual events in the game's own weapon code.
    local Debris = game:GetService("Debris")
    local Players = game:GetService("Players")
    local hud, crosshair,lastShot
    local projectiles = setmetatable({}, {__mode = "k"})
    local activeProjectiles = setmetatable({}, {__mode = "k"})
    local fpsLabel, fpsConnection

    local function beam(anchor, first, last, color, width, opacity, lifetime)
        local line = Instance.new("Beam")
        line.Attachment0, line.Attachment1 = first, last
        line.FaceCamera = true
        line.Segments = 1
        line.Width0, line.Width1 = width, width * 0.6
        line.LightEmission = 1
        line.LightInfluence = 0
        line.Color = ColorSequence.new(color)
        line.Transparency = NumberSequence.new(1 - opacity)
        line.Parent = anchor
        Shared.tween(line, lifetime, {Width0 = 0, Width1 = 0})
    end

    function Combat.Tracer(origin, endpoint)
        if not Settings.Get("tracers") or (endpoint - origin).Magnitude < 0.01 then return end
        local lifetime = Settings.Get("tracerLife")
        local anchor = Shared.anchor("NeonTracer", origin)
        local first = Shared.attachment(anchor, Vector3.zero)
        local last = Shared.attachment(anchor, anchor.CFrame:PointToObjectSpace(endpoint))
        local style = Settings.Get("tracerStyle")
        local color = Shared.Palette[Settings.Get("tracerColor")]
        if style == "Glow" then beam(anchor, first, last, color, 0.20, 0.55, lifetime) end
        beam(anchor, first, last, color:Lerp(Shared.Ice,0.45), style == "Thin" and 0.045 or 0.075, 0.97, lifetime * 0.85)
        if style == "Pulse" then
            local bead = Shared.anchor("NeonTracerPulse", origin, Vector3.new(0.21,0.21,0.21))
            bead.Shape, bead.Color, bead.Material, bead.Transparency = Enum.PartType.Ball, color, Enum.Material.Neon, 0
            Shared.tween(bead, lifetime*0.82, {Position=endpoint, Transparency=0.75})
            Debris:AddItem(bead,lifetime)
        end
        Debris:AddItem(anchor, lifetime + 0.04)
    end

    function Combat.Impact(position, normal)
        if not Settings.Get("impacts") then return end
        local up = (normal and normal.Magnitude > 0.001) and normal.Unit or Vector3.yAxis
        local point = position + up * 0.05
        Particles.Burst(point, up, Shared.Cyan, 13)
        local dot = Shared.anchor("NeonImpact", point, Vector3.new(0.24, 0.24, 0.24))
        dot.Shape = Settings.Get("impactStyle") == "Cube" and Enum.PartType.Block or Enum.PartType.Ball
        dot.Color = Shared.Ice
        dot.Material = Enum.Material.Neon
        dot.Transparency = 0.05
        Shared.tween(dot, 0.32, {Size = Vector3.new(0.07, 0.07, 0.07), Transparency = 1})
        Debris:AddItem(dot, 0.36)
    end

    -- normal is optional. Leave it nil for a shot that did not hit a surface.
    function Combat.Shot(origin, endpoint, normal)
        local direction = endpoint - origin
        if direction.Magnitude < 0.01 then return end
        Combat.Tracer(origin, endpoint)
        if Settings.Get("shotPulse") then Combat.ShotPulse(endpoint) end
        if Settings.Get("muzzle") then Particles.Burst(origin, direction.Unit, Shared.Gold, 6) end
        if normal then Combat.Impact(endpoint, normal) end
    end

    -- For a moving game projectile. Remove the effect early via the second return value.
    function Combat.ProjectileTrail(part)
        if activeProjectiles[part] then return end
        local radius = math.clamp(part.Size.X * 0.4, 0.05, 0.4)
        local trail, remove = Shared.trail(part, Vector3.new(-radius, 0, 0), Vector3.new(radius, 0, 0), 0.18, Settings.Get("projectiles"))
        projectiles[trail] = true
        local destroying
        local function cleanup()
            if destroying then destroying:Disconnect() end
            activeProjectiles[part] = nil
            projectiles[trail] = nil
            remove()
        end
        destroying = part.Destroying:Connect(cleanup)
        activeProjectiles[part] = cleanup
        return trail, cleanup
    end

    function Combat.EndProjectile(part)
        if activeProjectiles[part] then activeProjectiles[part]() end
    end

    function Combat.RefreshProjectiles()
        for trail in pairs(projectiles) do
            if trail.Parent then trail.Enabled = Settings.Get("projectiles") else projectiles[trail] = nil end
        end
    end

    local function getHud()
        if hud and hud.Parent then return hud end
        hud = Instance.new("ScreenGui")
        hud.Name = "NeonCombatHUD"
        hud.ResetOnSpawn = false
        hud.IgnoreGuiInset = true
        hud.DisplayOrder = 3
        hud.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
        return hud
    end
    Combat.Hud = getHud

    local function reticle(name, offset, color, count)
        local center = Instance.new("Frame")
        center.Name = name
        center.AnchorPoint = Vector2.new(0.5, 0.5)
        center.Position = UDim2.fromScale(0.5, 0.5)
        center.Size = UDim2.fromOffset(0, 0)
        center.BackgroundTransparency = 1
        center.Parent = getHud()
        count=count or 4
        for i = 0, count-1 do
            local angle = offset + i * 360/count
            local rad = math.rad(angle)
            local dash = Instance.new("Frame")
            dash.AnchorPoint = Vector2.new(0.5, 0.5)
            dash.Position = UDim2.fromOffset(math.cos(rad) * 8, math.sin(rad) * 8)
            dash.Size = UDim2.fromOffset(7, 2)
            dash.BackgroundColor3 = color
            dash.BorderSizePixel = 0
            dash.Rotation = angle
            dash.Parent = center
        end
        return center
    end
    local function badge(name,style,color,size)
        local shape=Instance.new("Frame")
        shape.Name,shape.AnchorPoint,shape.Position=name,Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
        shape.Size,shape.BorderSizePixel,shape.BackgroundColor3=UDim2.fromOffset(size,size),0,color
        shape.BackgroundTransparency=style=="Pin" and 0 or 1
        if style=="Diamond" then shape.Rotation=45
        else
            local corner=Instance.new("UICorner")
            corner.CornerRadius,corner.Parent=UDim.new(.5,0),shape
        end
        if style~="Pin" then
            local stroke=Instance.new("UIStroke")
            stroke.Color,stroke.Thickness,stroke.Parent=color,1.5,shape
            Shared.tween(stroke,.14,{Transparency=1},.055)
        else Shared.tween(shape,.14,{BackgroundTransparency=1},.08) end
        shape.Parent=getHud()
        return shape
    end
    function Combat.ShotPulse(endpoint)
        local cam=workspace.CurrentCamera
        if not cam then return end
        local point,visible=cam:WorldToViewportPoint(endpoint)
        if not visible then return end
        if lastShot then lastShot:Destroy() end
        lastShot=badge("ShotPulse","Ring",Shared.Ice,5)
        lastShot.Position=UDim2.fromOffset(point.X,point.Y)
        Shared.tween(lastShot,.14,{Size=UDim2.fromOffset(12,12)})
        Debris:AddItem(lastShot,.22)
    end

    function Combat.RefreshCrosshair()
        if crosshair then crosshair:Destroy(); crosshair = nil end
        if not Settings.Get("crosshair") then return end
        local style = Settings.Get("reticleStyle")
        if style == "Cross" then
            crosshair = reticle("Crosshair", 0, Shared.Ice)
            local scale = Instance.new("UIScale")
            scale.Scale, scale.Parent = Settings.Get("reticleSize"), crosshair
        else
            crosshair = Instance.new("Frame")
            crosshair.Name, crosshair.AnchorPoint, crosshair.Position = "Crosshair", Vector2.new(0.5,0.5), UDim2.fromScale(0.5,0.5)
            local size = (style == "Dot" and 4 or 16) * Settings.Get("reticleSize")
            crosshair.Size, crosshair.BorderSizePixel = UDim2.fromOffset(size,size), 0
            crosshair.BackgroundColor3, crosshair.BackgroundTransparency = Shared.Ice, style=="Dot" and 0 or 1
            local corner = Instance.new("UICorner")
            corner.CornerRadius, corner.Parent = UDim.new(0.5,0), crosshair
            if style == "Ring" then
                local line = Instance.new("UIStroke")
                line.Color, line.Thickness, line.Parent = Shared.Ice, 1.5, crosshair
            end
            crosshair.Parent = getHud()
        end
    end

    function Combat.RefreshMeter()
        if fpsConnection then fpsConnection:Disconnect(); fpsConnection = nil end
        if fpsLabel then fpsLabel:Destroy(); fpsLabel = nil end
        if not Settings.Get("performance") then return end
        fpsLabel = Instance.new("TextLabel")
        fpsLabel.Name, fpsLabel.AnchorPoint, fpsLabel.Position = "NeonFPS", Vector2.new(1,0), UDim2.new(1,-20,0,48)
        fpsLabel.Size, fpsLabel.BackgroundTransparency = UDim2.fromOffset(108,22), 1
        fpsLabel.Font, fpsLabel.TextSize, fpsLabel.Text, fpsLabel.TextColor3 = Enum.Font.Code, 14, "", Shared.Ice
        fpsLabel.TextXAlignment, fpsLabel.TextStrokeTransparency, fpsLabel.Parent = Enum.TextXAlignment.Right, 0.4, getHud()
        local count, elapsed = 0, 0
        fpsConnection = game:GetService("RunService").RenderStepped:Connect(function(dt)
            elapsed, count = elapsed+dt, count+1
            if elapsed >= 0.5 then
                fpsLabel.Text = string.format("%d FPS", math.floor(count/elapsed+0.5))
                elapsed, count = 0, 0
            end
        end)
    end

    function Combat.ClearHud()
        if fpsConnection then fpsConnection:Disconnect(); fpsConnection = nil end
        for part in pairs(activeProjectiles) do Combat.EndProjectile(part) end
        if hud then hud:Destroy() end
        hud, crosshair, fpsLabel = nil, nil, nil
    end
end

-- Trajectory and area annotations supplied by the owning game's local weapon code.
local Zones = {}
do
    local Debris = game:GetService("Debris")
    local active = {}
    local function track(instance, lifetime)
        table.insert(active, instance)
        Debris:AddItem(instance, math.max(0.1, lifetime or 2))
    end
    function Zones.Trajectory(points, lifetime)
        if not Settings.Get("paths") or type(points)~="table" or #points<2 then return end
        local folder=Instance.new("Folder")
        folder.Name="NeonTrajectory"
        folder.Parent=workspace
        local count=math.min(#points-1,120)
        for i=1,count do
            local a,b=points[i],points[i+1]
            if typeof(a)=="Vector3" and typeof(b)=="Vector3" and (b-a).Magnitude>0.02 then
                local part=Instance.new("Part")
                part.Name="Segment"; part.Anchored=true; part.CanCollide=false; part.CanTouch=false; part.CanQuery=false
                part.Material=Enum.Material.Neon; part.Color=Color3.fromRGB(80,205,255); part.Transparency=0.16
                part.Size=Vector3.new(0.045,0.045,(b-a).Magnitude); part.CFrame=CFrame.lookAt((a+b)/2,b)
                part.Parent=folder
            end
        end
        track(folder, math.clamp(tonumber(lifetime) or 1.5,0.1,10))
    end
    function Zones.Area(position, radius, seconds, label, normal)
        if not Settings.Get("areaRings") or typeof(position)~="Vector3" then return end
        radius=math.clamp(tonumber(radius) or 5,0.5,100)
        local up=typeof(normal)=="Vector3" and normal.Magnitude>0.01 and normal.Unit or Vector3.yAxis
        local part=Instance.new("Part")
        part.Name="NeonAreaMarker"; part.Shape=Enum.PartType.Cylinder; part.Anchored=true
        part.CanCollide=false; part.CanTouch=false; part.CanQuery=false; part.Material=Enum.Material.Neon
        part.Color=Color3.fromRGB(70,190,255); part.Transparency=0.72
        part.Size=Vector3.new(0.035,radius*2,radius*2)
        part.CFrame=CFrame.lookAt(position+up*0.04,position+up)
        part.Parent=workspace
        track(part,math.clamp(tonumber(seconds) or 2,0.1,15))
    end
    function Zones.ClearPaths()
        for _,item in ipairs(active) do if item and item.Parent then item:Destroy() end end
        table.clear(active)
    end
    function Zones.Stop() Zones.ClearPaths() end
end

-- World
local World = {}
do
    local Lighting = game:GetService("Lighting")
    local RunService = game:GetService("RunService")
    local rgb = Color3.fromRGB
    -- Each look has its own horizon scatter, shadow fill, cloud bank and grade.
    local looks = {
        Dawn = {
hour=6.18, ambient=rgb(107,103,144), fill=rgb(161,148,169), exposure=0.09, softness=0.62,
            air=rgb(255,209,195), decay=rgb(130,115,166), density=0.28, haze=1.65, glare=0.32, offset=0.13,
            cloud=rgb(255,225,214), cover=0.32, thickness=0.37, tint=rgb(255,245,245), saturation=0.06, contrast=0.035, rays=0.095, weather="Motes",
        },
        Day = {
hour=13.25, ambient=rgb(111,133,155), fill=rgb(160,181,199), exposure=0.02, softness=0.26,
            air=rgb(210,233,255), decay=rgb(126,166,206), density=0.21, haze=0.55, glare=0.14, offset=0.06,
            cloud=rgb(252,253,255), cover=0.23, thickness=0.40, tint=rgb(250,254,255), saturation=0.07, contrast=0.06, rays=0.045, weather="Off",
        },
        Dusk = {
hour=17.75, ambient=rgb(98,99,135), fill=rgb(159,132,146), exposure=0.04, softness=0.58,
            air=rgb(255,195,156), decay=rgb(134,108,157), density=0.31, haze=1.85, glare=0.35, offset=0.11,
            cloud=rgb(255,211,185), cover=0.46, thickness=0.45, tint=rgb(255,238,229), saturation=0.11, contrast=0.065, rays=0.11, weather="Motes",
        },
        Night = {
hour=0.35, ambient=rgb(38,51,78), fill=rgb(70,88,130), exposure=-0.19, softness=0.82,
            air=rgb(116,148,205), decay=rgb(55,69,117), density=0.16, haze=0.86, glare=0.025, offset=0.12,
            cloud=rgb(112,139,184), cover=0.12, thickness=0.22, tint=rgb(194,220,255), saturation=-0.045, contrast=0.09, rays=0, weather="Off",
        },
        Storm = {
hour=15.7, ambient=rgb(77,90,108), fill=rgb(122,138,150), exposure=-0.24, softness=0.9,
            air=rgb(169,188,197), decay=rgb(93,109,133), density=0.38, haze=2.6, glare=0.02, offset=0.2,
            cloud=rgb(139,152,169), cover=0.91, thickness=0.84, tint=rgb(217,235,243), saturation=-0.23, contrast=0.055, rays=0.01, weather="Rain",
        },
        Winter = {
hour=9.35, ambient=rgb(116,134,159), fill=rgb(175,191,209), exposure=0.14, softness=0.78,
            air=rgb(219,235,247), decay=rgb(151,167,198), density=0.35, haze=2.1, glare=0.17, offset=0.12,
            cloud=rgb(230,238,250), cover=0.66, thickness=0.46, tint=rgb(231,246,255), saturation=-0.11, contrast=0.025, rays=0.055, weather="Snow",
        },
    }
    local layers = {}    local layers = {}
    local animation
    local function step(dt)
        local active = false
        for _, layer in pairs(layers) do
            if layer.object == Lighting or layer.object.Parent == layer.parent then
                for key, change in pairs(layer.blends) do
                    change.elapsed = math.min(1, change.elapsed + dt / 0.85)
                    local t = change.elapsed
                    local a = t * t * (3 - 2 * t)
                    if t == 1 then
                        layer.object[key] = change.finish
                        layer.blends[key] = nil
                    elseif key == "ClockTime" then
                        local delta = (change.finish - change.start + 12) % 24 - 12
                        layer.object[key] = (change.start + a * delta) % 24
                    elseif typeof(change.start) == "Color3" then
                        layer.object[key] = change.start:Lerp(change.finish, a)
                    else
                        layer.object[key] = change.start + (change.finish - change.start) * a
                    end
                end
                if next(layer.blends) then active = true end
            end
        end
        if not active and animation then animation:Disconnect(); animation = nil end
    end

    local function apply(className, parent, desired, smooth)
        local layer = layers[className]
        if layer and layer.object ~= Lighting and layer.object.Parent ~= parent then
            layers[className], layer = nil, nil
        end
        if not layer and not next(desired) then return end
        if not layer then
            local object = className == "Lighting" and Lighting or parent:FindFirstChildOfClass(className)
            local owned = not object
            if owned then
                object = Instance.new(className)
                object.Name = "Neon" .. className
                object.Parent = parent
            end
            layer = {object=object, parent=parent, owned=owned, original={}, goals={}, blends={}}
            layers[className] = layer
        end
        for key, value in pairs(layer.original) do
            if desired[key] == nil then
                layer.blends[key], layer.goals[key], layer.original[key] = nil, nil, nil
                layer.object[key] = value
            end
        end
        for key, target in pairs(desired) do
            if layer.goals[key] ~= target then
                local current = layer.object[key]
                if layer.original[key] == nil then layer.original[key] = current end
                layer.goals[key] = target
                local interpolate = type(target) == "number" or typeof(target) == "Color3"
                if smooth and interpolate and current ~= target and className ~= "Sky" then
                    layer.blends[key] = {start=current, finish=target, elapsed=0}
                else
                    layer.blends[key] = nil
                    layer.object[key] = target
                end
            end
        end
        if next(layer.blends) and not animation then animation = RunService.Heartbeat:Connect(step) end
        if not next(desired) then
            if layer.owned then layer.object:Destroy() end
            layers[className] = nil
        end
    end

    function World.Weather()
        local mode = Settings.Get("weather")
        if mode ~= "Auto" then return mode end
        local look = looks[Settings.Get("preset")]
        return look and look.weather or "Off"
    end

    function World.Refresh(smooth)
        local look = looks[Settings.Get("preset")]
        local light, air, clouds, grade, rays, bloom, focus = {}, {}, {}, {}, {}, {}, {}
        if look then
            light.ClockTime, light.Ambient, light.OutdoorAmbient = look.hour, look.ambient, look.fill
            light.ExposureCompensation, light.ShadowSoftness = look.exposure, look.softness
            air.Color, air.Decay, air.Density, air.Haze, air.Glare, air.Offset = look.air, look.decay, look.density, look.haze, look.glare, look.offset
            clouds.Enabled, clouds.Color, clouds.Cover, clouds.Density = true, look.cloud, look.cover, look.thickness
            grade.Enabled, grade.TintColor, grade.Contrast, grade.Saturation = true, look.tint, look.contrast, look.saturation
            rays.Enabled = Settings.Get("sunRays") and look.rays > 0
            rays.Intensity, rays.Spread = look.rays, 0.71
        end
        if Settings.Get("customTime") then light.ClockTime = Settings.Get("hour") end
        if Settings.Get("manualAir") then
            air.Haze, clouds.Cover, clouds.Enabled = Settings.Get("haze"), Settings.Get("cloudCover"), true
        end
        local clock=light.ClockTime
        local isNight=clock~=nil and (clock>=19 or clock<5)
        if Settings.Get("bloom") then
            bloom.Enabled, bloom.Intensity, bloom.Threshold, bloom.Size = true, Settings.Get("bloomPower"), 1.12, 24
        elseif isNight then
            -- Gentle halo around the moon and the brightest stars without washing out the sky.
            local borealis=Settings.Get("preset")=="Borealis"
            bloom.Enabled, bloom.Intensity, bloom.Threshold, bloom.Size =
                true, borealis and 0.24 or 0.18, 0.86, borealis and 38 or 34
        end
        if Settings.Get("dof") then
            focus.Enabled, focus.FocusDistance, focus.InFocusRadius = true, Settings.Get("focus"), 32
            focus.NearIntensity, focus.FarIntensity = 0.035, 0.14
        end
        apply("Lighting", Lighting, light, smooth)
        apply("Clouds", workspace.Terrain, clouds, smooth)
        apply("Atmosphere", Lighting, air, smooth)
        apply("ColorCorrectionEffect", Lighting, grade, smooth)
        apply("SunRaysEffect", Lighting, rays, smooth)
        apply("BloomEffect", Lighting, bloom, smooth)
        apply("DepthOfFieldEffect", Lighting, focus, smooth)
    end
    function World.Release()
        if animation then animation:Disconnect(); animation = nil end
        for name, layer in pairs(layers) do apply(name, layer.parent, {}, false) end
    end

    function World.Map()
            Settings.Set("shader","Clear")
        Settings.Set("customTime", false)
        Settings.Set("manualAir", false)
        Settings.Set("bloom", false)
        Settings.Set("dof", false)
        Settings.Set("weather", "Auto")
        Settings.Set("preset", "Map")
    end
end

-- Camera color treatments and world-space aurora
local Finish={}
do
    local rgb=Color3.fromRGB
    local looks={
        Cinema={rgb(248,240,225),-.13,.17,.025,.24}, Ice={rgb(198,232,255),-.07,.12,.02,.20},
        Gold={rgb(255,217,172),.18,.085,.03,.27}, Violet={rgb(226,203,253),.14,.14,0,.25},
        Noir={rgb(232,236,244),-1,.28,-.015,.07}, Pearl={rgb(246,229,239),-.22,-.045,.06,.28},
    }
    local grade,bloom,anchor,heartbeat
    local samples={}
    local function clearAurora()
        if heartbeat then heartbeat:Disconnect(); heartbeat=nil end
        if anchor then anchor:Destroy(); anchor=nil end
        samples={}
    end
    local function aurora()
        anchor=Shared.anchor("NeonAurora",Vector3.zero)
        local colors={rgb(93,246,190),rgb(75,190,235),rgb(137,145,255),rgb(100,224,220),rgb(178,125,235)}
        -- Fine, layered aurora curtains: narrow beams, soft edges and staggered motion.
        local ribbonCount,segments=5,42
        for ribbon=1,ribbonCount do
            local previous
            local phase=ribbon*1.37
            local radius=535+(ribbon-1)*29
            for j=0,segments do
                local u=j/segments
                local angle=-1.42+u*2.84
                local x,z=math.sin(angle)*radius,math.cos(angle)*radius
                local edgeFade=math.sin(math.pi*u)^0.65
                local baseY=184+(ribbon-1)*17+math.sin(angle*1.65+phase)*31
                local attachment=Instance.new("Attachment")
                attachment.Position=Vector3.new(x,baseY,z)
                attachment.Axis=Vector3.new(math.cos(angle),0.12,-math.sin(angle)).Unit
                attachment.Parent=anchor
                local sample={p=attachment,x=x,y=baseY,z=z,angle=angle,phase=phase,edge=edgeFade,ribbon=ribbon}
                table.insert(samples,sample)
                if previous then
                    local beam=Instance.new("Beam")
                    beam.Attachment0,beam.Attachment1=previous,attachment
                    beam.CurveSize0,beam.CurveSize1=17,17
                    beam.Segments,beam.FaceCamera,beam.LightEmission=20,true,0.95
                    local width=(2.6+(ribbon%2)*1.0)*edgeFade
                    beam.Width0,beam.Width1=width,width*1.08
                    local color=colors[ribbon]
                    beam.Color=ColorSequence.new(color:Lerp(colors[ribbon%#colors+1],0.12),color:Lerp(colors[ribbon%#colors+1],0.32))
                    local transparency=0.68+(1-edgeFade)*0.28
                    beam.Transparency=NumberSequence.new({
                        NumberSequenceKeypoint.new(0,1),
                        NumberSequenceKeypoint.new(0.16,transparency),
                        NumberSequenceKeypoint.new(0.84,transparency),
                        NumberSequenceKeypoint.new(1,1),
                    })
                    beam.Parent=anchor
                end
                previous=attachment
            end
        end
        local t,dtSum=0,0
        heartbeat=game:GetService("RunService").Heartbeat:Connect(function(dt)
            local cam=workspace.CurrentCamera
            if not cam or not anchor or not anchor.Parent then return end
            anchor.Position=cam.CFrame.Position
            t,dtSum=t+dt,dtSum+dt
            if dtSum<1/24 then return end
            dtSum=0
            for _,sample in ipairs(samples) do
                local wave=math.sin(sample.angle*2.4+t*0.23+sample.phase)*17
                    +math.sin(sample.angle*5.2-t*0.17+sample.phase*0.7)*7
                    +math.sin(sample.angle*8.0+t*0.11+sample.phase*1.4)*2.5
                local drift=math.sin(t*0.12+sample.phase)*5
                sample.p.Position=Vector3.new(sample.x,sample.y+wave+drift,sample.z)
            end
        end)
    end
    function Finish.Refresh()
        local look=looks[Settings.Get("shader")]
        local cam=workspace.CurrentCamera
        if grade and (not look or grade.Parent~=cam) then grade:Destroy(); bloom:Destroy(); grade,bloom=nil,nil end
        if look and cam then
            if not grade then
                grade=Instance.new("ColorCorrectionEffect"); grade.Name,grade.Parent="NeonGrade",cam
                bloom=Instance.new("BloomEffect"); bloom.Name,bloom.Parent="NeonGradeBloom",cam
            end
            local k=Settings.Get("shaderMix")
            grade.TintColor=Color3.new(1,1,1):Lerp(look[1],k)
            grade.Saturation,grade.Contrast,grade.Brightness=look[2]*k,look[3]*k,look[4]*k
            bloom.Intensity,bloom.Threshold,bloom.Size=look[5]*k,1.22,24
        end
        local wanted=Settings.Get("preset")=="Borealis"
        if wanted and not anchor then aurora() elseif not wanted and anchor then clearAurora() end
    end
    function Finish.Stop()
        if grade then grade:Destroy(); bloom:Destroy(); grade,bloom=nil,nil end
        clearAurora()
    end
end

-- Camera presentation settings. Does not alter aiming or weapon logic.
local View = {}
do
    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local player = Players.LocalPlayer
    local oldFov
    local oldCameraOffset
    local function camera() return workspace.CurrentCamera end
    local function humanoid()
        local character=player.Character
        return character and character:FindFirstChildOfClass("Humanoid")
    end
    function View.Refresh()
        local cam=camera()
        if not cam then return end
        if oldFov==nil then oldFov=cam.FieldOfView end
        if Settings.Get("customFov") then cam.FieldOfView=math.clamp(tonumber(Settings.Get("fov")) or 75,40,110)
        elseif oldFov then cam.FieldOfView=oldFov end
        local hum=humanoid()
        if hum then
            if oldCameraOffset==nil then oldCameraOffset=hum.CameraOffset end
            if Settings.Get("thirdPerson") then
                hum.CameraOffset=Vector3.new(0,0,math.clamp(tonumber(Settings.Get("cameraDistance")) or 10,3,22))
            elseif oldCameraOffset then hum.CameraOffset=oldCameraOffset end
        end
    end
    function View.Pose(base)
        if typeof(base)~="CFrame" then return base end
        return base * CFrame.new(tonumber(Settings.Get("viewX")) or 0,tonumber(Settings.Get("viewY")) or 0,tonumber(Settings.Get("viewZ")) or 0)
    end
    function View.Stop()
        local cam=camera()
        if cam and oldFov then cam.FieldOfView=oldFov end
        local hum=humanoid()
        if hum and oldCameraOffset then hum.CameraOffset=oldCameraOffset end
        oldFov,oldCameraOffset=nil,nil
    end
end

-- RMB tracer input: no tool, shot-event, or weapon hierarchy discovery.
local Weapons={}
do
    local input=game:GetService("UserInputService")
    local inputConnection

    function Weapons.Shot(origin,endpoint,normal)
        if typeof(origin)=="Vector3" and typeof(endpoint)=="Vector3"
            and (normal==nil or typeof(normal)=="Vector3") then
            Combat.Shot(origin,endpoint,normal)
        end
    end

    local function drawRmbTracer()
        if not Settings.Get("tracers") then return end
        if input:GetFocusedTextBox() or playerScripts:GetAttribute("NeonMenuOpen") then return end
        local camera=workspace.CurrentCamera
        if not camera then return end
        local origin=camera.CFrame.Position
        local direction=camera.CFrame.LookVector
        if direction.Magnitude<0.001 then return end
        local range=1000
        local ok,attribute=pcall(function() return localPlayer:GetAttribute("VisualRange") end)
        if ok and type(attribute)=="number" then range=math.clamp(attribute,1,5000) end
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        local excluded={camera}
        if localPlayer.Character then table.insert(excluded,1,localPlayer.Character) end
        params.FilterDescendantsInstances=excluded
        params.IgnoreWater=true
        local hit=workspace:Raycast(origin,direction.Unit*range,params)
        local endpoint=hit and hit.Position or (origin+direction.Unit*range)
        Combat.Tracer(origin,endpoint)
    end

    function Weapons.Bind()
        if inputConnection then inputConnection:Disconnect(); inputConnection=nil end
        inputConnection=input.InputBegan:Connect(function(io)
            if io.UserInputType==Enum.UserInputType.MouseButton2 then drawRmbTracer() end
        end)
        return function()
            if inputConnection then inputConnection:Disconnect(); inputConnection=nil end
        end
    end
end

-- Movement assists: Snap Tap, Edge Jump, Auto Bhop, JumpBug, EdgeBug,
-- keystrokes, speed graph, and movement recording/playback.
local MovementAssist = {}
do
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local CAS = game:GetService("ContextActionService")
    local player = Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")

    local keyDown = {}
    local lastHorizontal = nil
    local humanoid, root, character
    local recording, playing = false, false
    local samples = {}
    local recordClock, sampleClock = 0, 0
    local playbackClock, playbackIndex = 0, 1
    local playbackMove = Vector3.zero
    local pendingJump = false
    local lastGrounded = false
    local status = "Готово"
    local stateConnection
    local charAddedConnection, charRemovedConnection
    local charChildAdded, charChildRemoved
    local jumpBugToggleActive, edgeBugToggleActive = false, false
    local jbActiveUntil = 0
    local ebActive = false
    local ebStartTime = 0
    local fallFrames = 0
    local wasAir = true
    local landedFrame = false
    local jbCooldown = 0
    local lastJbChar = nil
    local lastUpdate = 0
    local graphLastPosition, graphLastTime = nil, 0
    local graphSmoothed = 0
    local graphHistory, peakHistory = {}, {}
    local overlayGui, keyFrame, graphFrame, graphLabel, peakLabel, jbLabel, ebLabel
    local keyElements, graphLines = {}, {}
    local bound = false
    local links = {}
    local ACTION = "NeonVisualsMovementAssist"
    local MAX_SAMPLES = 12000
    local renderBound = false
    local heartbeatConnection
    local RENDER_STEP = "NeonVisualsMovementAssistRender"
    local JB_VERT_BOOST, JB_HORIZ_BOOST, JB_MIN_FRAMES = 3, 2, 3

    local jbebParams = RaycastParams.new()
    jbebParams.FilterType = Enum.RaycastFilterType.Exclude
    jbebParams.IgnoreWater = true
    jbebParams.RespectCanCollide = true

    local function menuOpen()
        local gui = player:FindFirstChildOfClass("PlayerGui")
        local screen = gui and gui:FindFirstChild("NeonVisualsMenu")
        local bounds = screen and screen:FindFirstChild("Bounds")
        local panel = bounds and bounds:FindFirstChild("Panel")
        return panel ~= nil and panel.Visible
    end

    local function inputToken(setting, fallback)
        local name = tostring(Settings.Get(setting) or fallback)
        local key = Enum.KeyCode[name]
        if key then return "key", key end
        local inputType = Enum.UserInputType[name]
        if inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.MouseButton2
            or inputType == Enum.UserInputType.MouseButton3 then
            return "mouse", inputType
        end
        return "key", Enum.KeyCode[fallback]
    end

    local function inputHeld(setting, fallback)
        local kind, token = inputToken(setting, fallback)
        if kind == "mouse" then return Input:IsMouseButtonPressed(token) end
        return Input:IsKeyDown(token)
    end

    local function inputMatches(inputObject, setting, fallback)
        local kind, token = inputToken(setting, fallback)
        if kind == "mouse" then return inputObject.UserInputType == token end
        return inputObject.KeyCode == token
    end

    local function palette(name)
        return Shared.Palette[name] or Shared.Ice
    end

    local function clearKeys()
        table.clear(keyDown)
        jumpBugToggleActive, edgeBugToggleActive = false, false
    end

    local function actionHandler(_, inputState, inputObject)
        if not inputObject then return Enum.ContextActionResult.Pass end
        local code = inputObject.KeyCode
        if inputState == Enum.UserInputState.Begin then
            keyDown[code] = true
            if code == Enum.KeyCode.A or code == Enum.KeyCode.D then lastHorizontal = code end
        elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
            keyDown[code] = nil
        end
        if Input:GetFocusedTextBox() or menuOpen() then clearKeys() end
        return Enum.ContextActionResult.Pass
    end

    local function refreshBinding()
        local shouldBind = Settings.Get("snapTap") or playing
        if shouldBind and not bound then
            CAS:BindActionAtPriority(ACTION, actionHandler, false, Enum.ContextActionPriority.High.Value + 50,
                Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D)
            bound = true
        elseif not shouldBind and bound then
            CAS:UnbindAction(ACTION)
            bound = false
            clearKeys()
        end
    end

    local function stopPlayback()
        if not playing then return end
        playing = false
        playbackMove = Vector3.zero
        if humanoid and humanoid.Parent then humanoid:Move(Vector3.zero, false) end
        status = "Воспроизведение остановлено"
        refreshBinding()
    end

    function MovementAssist.StartRecording()
        if playing then stopPlayback() end
        samples = {}
        recording = true
        recordClock, sampleClock = 0, 0
        pendingJump = false
        status = "Запись движения…"
        Settings.Set("moveRecorder", true)
    end

    function MovementAssist.StopRecording()
        recording = false
        Settings.Set("moveRecorder", false)
        status = "Записано: "
    end

    function MovementAssist.StartPlayback()
        if #samples < 2 then status = "Сначала сделай запись"; return false end
        if recording then MovementAssist.StopRecording() end
        playbackClock, playbackIndex = 0, 1
        playbackMove = Vector3.zero
        playing = true
        status = "Воспроизведение запущено"
        refreshBinding()
        return true
    end

    function MovementAssist.Stop()
        stopPlayback()
        if recording then MovementAssist.StopRecording() end
        status = "Остановлено"
    end

    function MovementAssist.Clear()
        MovementAssist.Stop()
        samples = {}
        status = "Запись очищена"
    end

    function MovementAssist.Status()
        if recording then
            return L("Запись движения…") .. " · " .. tostring(#samples) .. " / " .. tostring(MAX_SAMPLES)
        end
        if playing then return L(status) end
        if status == "Записано: " then return L("Записано: ") .. tostring(#samples) .. L(" точек") end
        if #samples > 0 then return L(status) .. " · " .. tostring(#samples) .. L(" точек") end
        return L(status)
    end

    local function createOverlay()
        if overlayGui and overlayGui.Parent then return end
        overlayGui = Instance.new("ScreenGui")
        overlayGui.Name = "NeonMovementOverlay"
        overlayGui.ResetOnSpawn = false
        overlayGui.IgnoreGuiInset = true
        overlayGui.DisplayOrder = 6
        overlayGui.Parent = playerGui

        keyFrame = Instance.new("Frame")
        keyFrame.Name = "Keystrokes"
        keyFrame.Size = UDim2.fromOffset(170, 140)
        keyFrame.Position = UDim2.new(1, -184, 0, 72)
        keyFrame.BackgroundTransparency = 1
        keyFrame.Visible = false
        keyFrame.Parent = overlayGui

        local function keyTile(id, text, size, position)
            local frame = Instance.new("Frame")
            frame.Name = id
            frame.Size, frame.Position = size, position
            frame.BackgroundColor3 = Color3.fromRGB(28, 37, 49)
            frame.BackgroundTransparency = 0.12
            frame.BorderSizePixel = 0
            frame.Parent = keyFrame
            local corner = Instance.new("UICorner")
            corner.CornerRadius, corner.Parent = UDim.new(0, 6), frame
            local label = Instance.new("TextLabel")
            label.Size = UDim2.fromScale(1, 1)
            label.BackgroundTransparency = 1
            label.Text = text
            label.Font = Enum.Font.GothamBold
            label.TextSize = 20
            label.TextColor3 = Color3.fromRGB(235, 244, 255)
            label.TextStrokeTransparency = 0.45
            label.Parent = frame
            keyElements[id] = {Frame = frame, Label = label}
        end
        keyTile("W", "W", UDim2.fromOffset(50, 50), UDim2.new(0.5, -25, 0, 0))
        keyTile("A", "A", UDim2.fromOffset(50, 50), UDim2.new(0, 0, 0, 55))
        keyTile("S", "S", UDim2.fromOffset(50, 50), UDim2.new(0.5, -25, 0, 55))
        keyTile("D", "D", UDim2.fromOffset(50, 50), UDim2.new(1, -50, 0, 55))
        keyTile("C", "C", UDim2.fromOffset(50, 30), UDim2.new(0, 0, 0, 110))
        keyTile("Space", "", UDim2.fromOffset(115, 30), UDim2.new(0, 55, 0, 110))

        graphFrame = Instance.new("Frame")
        graphFrame.Name = "SpeedGraph"
        graphFrame.Size = UDim2.fromOffset(200, 120)
        graphFrame.Position = UDim2.new(0.5, -100, 0.84, 0)
        graphFrame.BackgroundColor3 = Color3.fromRGB(10, 17, 26)
        graphFrame.BackgroundTransparency = 0.26
        graphFrame.BorderSizePixel = 0
        graphFrame.Visible = false
        graphFrame.Parent = overlayGui
        local graphCorner = Instance.new("UICorner")
        graphCorner.CornerRadius, graphCorner.Parent = UDim.new(0, 7), graphFrame
        graphLabel = Instance.new("TextLabel")
        graphLabel.Size = UDim2.new(1, -8, 0, 20)
        graphLabel.Position = UDim2.fromOffset(4, 99)
        graphLabel.BackgroundTransparency = 1
        graphLabel.Font = Enum.Font.GothamBold
        graphLabel.TextSize = 17
        graphLabel.TextXAlignment = Enum.TextXAlignment.Left
        graphLabel.Text = "0.0"
        graphLabel.Parent = graphFrame
        peakLabel = Instance.new("TextLabel")
        peakLabel.Size = UDim2.new(1, -8, 0, 17)
        peakLabel.Position = UDim2.fromOffset(4, 81)
        peakLabel.BackgroundTransparency = 1
        peakLabel.Font = Enum.Font.GothamMedium
        peakLabel.TextSize = 13
        peakLabel.TextXAlignment = Enum.TextXAlignment.Left
        peakLabel.Text = "Peak 0.0"
        peakLabel.Visible = false
        peakLabel.Parent = graphFrame
        for i = 1, 59 do
            local line = Instance.new("Frame")
            line.Name = "SpeedLine" .. i
            line.AnchorPoint = Vector2.new(0.5, 0.5)
            line.BorderSizePixel = 0
            line.Size = UDim2.fromOffset(0, 2)
            line.Visible = false
            line.Parent = graphFrame
            graphLines[i] = line
        end

        local function indicatorLabel(name, text, x)
            local label = Instance.new("TextLabel")
            label.Name = name
            label.Size = UDim2.fromOffset(40, 30)
            label.Position = UDim2.new(0.5, x, 1, -54)
            label.BackgroundTransparency = 1
            label.Font = Enum.Font.GothamBold
            label.TextSize = 18
            label.Text = text
            label.TextColor3 = Color3.new(1, 1, 1)
            label.TextStrokeTransparency = 0
            label.TextStrokeColor3 = Color3.new(0, 0, 0)
            label.TextXAlignment = Enum.TextXAlignment.Center
            label.Visible = false
            label.Parent = overlayGui
            return label
        end
        jbLabel = indicatorLabel("JumpBugIndicator", "jb", -38)
        ebLabel = indicatorLabel("EdgeBugIndicator", "eb", 2)
    end

    local function updateMovementOverlays(now)
        if now - lastUpdate < 0.05 then return end
        lastUpdate = now
        createOverlay()

        local displayOn = Settings.Get("movementDisplay") == true
        keyFrame.Visible = displayOn
        if displayOn then
            local color = palette(Settings.Get("displayColor"))
            local map = {
                {Id = "W", Code = Enum.KeyCode.W}, {Id = "A", Code = Enum.KeyCode.A},
                {Id = "S", Code = Enum.KeyCode.S}, {Id = "D", Code = Enum.KeyCode.D},
                {Id = "C", Codes = {Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl, Enum.KeyCode.C}},
                {Id = "Space", Code = Enum.KeyCode.Space},
            }
            for _, item in ipairs(map) do
                local pressed = false
                if item.Code then
                    pressed = Input:IsKeyDown(item.Code)
                else
                    for _, code in ipairs(item.Codes) do
                        if Input:IsKeyDown(code) then pressed = true; break end
                    end
                end
                local element = keyElements[item.Id]
                if element then
                    element.Frame.BackgroundColor3 = pressed and color or Color3.fromRGB(28, 37, 49)
                    element.Label.TextColor3 = pressed and Color3.new(1, 1, 1) or Color3.fromRGB(220, 230, 242)
                end
            end
        end

        local graphOn = Settings.Get("speedGraph") == true
        graphFrame.Visible = graphOn
        if graphOn then
            local position = root and root.Parent and root.Position or nil
            local speed = 0
            if position and graphLastPosition and graphLastTime > 0 then
                local elapsed = now - graphLastTime
                if elapsed > 0 then
                    speed = Vector3.new(position.X - graphLastPosition.X, 0, position.Z - graphLastPosition.Z).Magnitude / elapsed
                end
            end
            graphLastPosition, graphLastTime = position, now
            graphSmoothed += (speed - graphSmoothed) * 0.3
            local maxSpeed = math.clamp(Settings.Get("graphMaxSpeed") or 50, 10, 200)
            graphHistory[#graphHistory + 1] = math.min(graphSmoothed, maxSpeed)
            if #graphHistory > 60 then table.remove(graphHistory, 1) end
            local color = palette(Settings.Get("graphColor"))
            graphLabel.Text = string.format("Speed  %.1f", math.floor(graphSmoothed * 10 + 0.5) / 10)
            graphLabel.TextColor3 = color
            if Settings.Get("showPeakVelocity") then
                peakHistory[#peakHistory + 1] = {time = now, speed = graphSmoothed}
                while #peakHistory > 0 and now - peakHistory[1].time > 5 do table.remove(peakHistory, 1) end
                local peak = 0
                for _, item in ipairs(peakHistory) do if item.speed > peak then peak = item.speed end end
                peakLabel.Text = string.format("Peak  %.1f", math.floor(peak * 10 + 0.5) / 10)
                peakLabel.TextColor3 = peak >= 30 and Color3.fromRGB(255, 90, 90)
                    or (peak >= 20 and Color3.fromRGB(255, 220, 100) or Color3.fromRGB(225, 235, 248))
                peakLabel.Visible = true
            else
                peakLabel.Visible = false
            end
            local width = graphFrame.AbsoluteSize.X
            local height = graphFrame.AbsoluteSize.Y - 42
            local step = width / 60
            for i = 1, 59 do
                local line = graphLines[i]
                if i < #graphHistory then
                    local v1, v2 = graphHistory[i] or 0, graphHistory[i + 1] or 0
                    local h1, h2 = (v1 / maxSpeed) * height, (v2 / maxSpeed) * height
                    local x1, x2 = (i - 1) * step, i * step
                    local y1, y2 = height - h1 + 3, height - h2 + 3
                    local delta = Vector2.new(x2 - x1, y2 - y1)
                    line.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
                    line.Size = UDim2.fromOffset(delta.Magnitude, 2)
                    line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
                    line.BackgroundColor3 = color
                    line.Visible = true
                else
                    line.Visible = false
                end
            end
        else
            graphLastPosition, graphLastTime = nil, 0
        end

        local indicatorsOn = Settings.Get("jbebIndicator") == true
        jbLabel.Visible = indicatorsOn and now < jbActiveUntil
        ebLabel.Visible = indicatorsOn and ebActive
        jbLabel.TextColor3 = palette(Settings.Get("jbColor"))
        ebLabel.TextColor3 = palette(Settings.Get("ebColor"))
    end

    local function setRayFilter(char)
        if lastJbChar == char then return end
        lastJbChar = char
        jbebParams.FilterDescendantsInstances = {char, workspace.CurrentCamera}
    end

    local groundOffsets = {
        Vector3.zero, Vector3.new(0.8, 0, 0), Vector3.new(-0.8, 0, 0),
        Vector3.new(0, 0, 0.8), Vector3.new(0, 0, -0.8),
    }

    local function gameGroundCheck(position)
        for _, offset in ipairs(groundOffsets) do
            local hit = workspace:Raycast(position + offset, Vector3.new(0, -3.1, 0), jbebParams)
            if hit and hit.Normal.Y > 0.7 and hit.Instance.CanCollide then return true end
        end
        return false
    end

    local function edgeProbe()
        return math.clamp(tonumber(Settings.Get("edgeBugRange")) or 8, 2, 20) / 4
    end

    local function isNearEdge(position)
        local center = workspace:Raycast(position, Vector3.new(0, -3.5, 0), jbebParams)
        if center and center.Normal.Y > 0.7 then return false end
        local probe = edgeProbe()
        local diagonal = probe * 0.75
        local sideOffsets = {
            Vector3.new(probe, 0, 0), Vector3.new(-probe, 0, 0),
            Vector3.new(0, 0, probe), Vector3.new(0, 0, -probe),
            Vector3.new(diagonal, 0, diagonal), Vector3.new(-diagonal, 0, diagonal),
            Vector3.new(diagonal, 0, -diagonal), Vector3.new(-diagonal, 0, -diagonal),
        }
        local sideHits = 0
        for _, offset in ipairs(sideOffsets) do
            local hit = workspace:Raycast(position + offset, Vector3.new(0, -math.max(5, probe + 3), 0), jbebParams)
            if hit and hit.Normal.Y > 0.7 then sideHits += 1 end
        end
        if sideHits >= 2 then return true end
        local wallDirs = {Vector3.new(probe, 0, 0), Vector3.new(-probe, 0, 0),
            Vector3.new(0, 0, probe), Vector3.new(0, 0, -probe)}
        for yOffset = 0, -3, -1 do
            for _, direction in ipairs(wallDirs) do
                local origin = position + Vector3.new(0, yOffset, 0)
                local hit = workspace:Raycast(origin, direction, jbebParams)
                if hit and (origin - hit.Position).Magnitude < probe then return true end
            end
        end
        return false
    end

    local function stillOnEdge(position)
        local center = workspace:Raycast(position, Vector3.new(0, -3.5, 0), jbebParams)
        if center and center.Normal.Y > 0.7 then return false end
        local probe = edgeProbe()
        for _, offset in ipairs({Vector3.new(probe * 0.75, 0, 0), Vector3.new(-probe * 0.75, 0, 0),
            Vector3.new(0, 0, probe * 0.75), Vector3.new(0, 0, -probe * 0.75)}) do
            local hit = workspace:Raycast(position + offset, Vector3.new(0, -math.max(5, probe + 3), 0), jbebParams)
            if hit then return true end
        end
        for _, direction in ipairs({Vector3.new(probe, 0, 0), Vector3.new(-probe, 0, 0),
            Vector3.new(0, 0, probe), Vector3.new(0, 0, -probe)}) do
            local hit = workspace:Raycast(position, direction, jbebParams)
            if hit and (position - hit.Position).Magnitude < probe then return true end
        end
        return false
    end

    local function modeActive(enabledKey, modeKey, keyKey, toggleState, fallback)
        if not Settings.Get(enabledKey) then return false end
        local mode = Settings.Get(modeKey)
        if mode == "Always" then return true end
        if mode == "Toggle" then return toggleState end
        if mode == "Hold" then return inputHeld(keyKey, fallback) end
        return false
    end

    local function resetJumpBugState()
        fallFrames, wasAir, landedFrame, jbCooldown = 0, true, false, 0
        ebActive, ebStartTime, jbActiveUntil = false, 0, 0
        lastJbChar = nil
    end

    local function jumpBugEdgeBugStep(dt)
        local now = os.clock()
        if not (character and character.Parent and humanoid and root and root.Parent and humanoid.Health > 0) then
            resetJumpBugState()
            return
        end
        local open = menuOpen() or Input:GetFocusedTextBox() ~= nil
        local jbOn = not open and modeActive("jumpBug", "jumpBugMode", "jumpBugKey", jumpBugToggleActive, "V")
        local ebOn = not open and modeActive("edgeBug", "edgeBugMode", "edgeBugKey", edgeBugToggleActive, "B")
        if not jbOn and not ebOn and not ebActive then return end

        setRayFilter(character)
        local velocity = root.AssemblyLinearVelocity
        local position = root.Position
        local vertical = velocity.Y
        local inAir = humanoid.FloorMaterial == Enum.Material.Air
        local onGround = gameGroundCheck(position)
        jbCooldown = math.max(0, jbCooldown - dt)

        if ebActive then
            if not ebOn then
                ebActive = false
            elseif (onGround and vertical <= 1) or not stillOnEdge(position)
                or (now - ebStartTime > (tonumber(Settings.Get("edgeBugMaxDuration")) or 2)) then
                ebActive = false
            else
                root.AssemblyLinearVelocity = Vector3.new(velocity.X * 0.995, 0, velocity.Z * 0.995)
                return
            end
        end

        local gameThinksGrounded = (onGround and vertical <= 1) or not inAir
        if not gameThinksGrounded then
            wasAir = true
            landedFrame = false
            if vertical < -1 then fallFrames += 1 end
        end
        if gameThinksGrounded and wasAir then
            landedFrame = true
            wasAir = false
        elseif gameThinksGrounded and not wasAir then
            landedFrame = false
        end

        if jbOn and landedFrame and jbCooldown <= 0 and fallFrames >= JB_MIN_FRAMES then
            local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
            local power = math.clamp(tonumber(Settings.Get("jumpBugPower")) or 1, 0.5, 3)
            local newHorizontal = math.min(horizontalSpeed + JB_HORIZ_BOOST * power, 24.5)
            local newVertical = vertical + JB_VERT_BOOST * power
            if horizontalSpeed > 0.5 then
                local direction = Vector3.new(velocity.X, 0, velocity.Z).Unit
                root.AssemblyLinearVelocity = Vector3.new(direction.X * newHorizontal, newVertical, direction.Z * newHorizontal)
            else
                root.AssemblyLinearVelocity = Vector3.new(velocity.X, newVertical, velocity.Z)
            end
            jbCooldown = 0.4
            jbActiveUntil = now + 0.2
            fallFrames = 0
        end

        if gameThinksGrounded and not landedFrame then fallFrames = 0 end

        if ebOn and not gameThinksGrounded and vertical < -8 and not ebActive and now >= jbActiveUntil then
            if isNearEdge(position) then
                ebActive = true
                ebStartTime = now
                fallFrames = 0
                root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
            end
        end
    end

    local function bindCharacter(char)
        if stateConnection then stateConnection:Disconnect(); stateConnection = nil end
        if charChildAdded then charChildAdded:Disconnect(); charChildAdded = nil end
        if charChildRemoved then charChildRemoved:Disconnect(); charChildRemoved = nil end
        character = char
        humanoid, root = nil, nil
        lastGrounded = false
        resetJumpBugState()
        local function refresh()
            if character ~= char then return end
            local nextHumanoid = char and char:FindFirstChildOfClass("Humanoid")
            local nextRoot = char and char:FindFirstChild("HumanoidRootPart")
            if nextHumanoid == humanoid and nextRoot == root then return end
            if stateConnection then stateConnection:Disconnect(); stateConnection = nil end
            humanoid, root = nextHumanoid, nextRoot
            if humanoid then
                stateConnection = humanoid.StateChanged:Connect(function(_, newState)
                    if newState == Enum.HumanoidStateType.Jumping then
                        pendingJump = true
                    elseif newState == Enum.HumanoidStateType.Freefall then
                        if Settings.Get("edgeJump") and lastGrounded and not menuOpen() then
                            local velocity = root and root.Parent and root.AssemblyLinearVelocity or Vector3.zero
                            local planarSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
                            if humanoid.MoveDirection.Magnitude > 0.05 or planarSpeed > 1 then
                                humanoid.Jump = true
                                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                            end
                        end
                    end
                end)
            end
        end
        if char then
            refresh()
            charChildAdded = char.ChildAdded:Connect(refresh)
            charChildRemoved = char.ChildRemoved:Connect(refresh)
        end
        if playing then stopPlayback() end
    end

    links[#links + 1] = player.CharacterAdded:Connect(bindCharacter)
    links[#links + 1] = player.CharacterRemoving:Connect(function(char)
        if character == char then bindCharacter(nil) end
    end)
    if player.Character then bindCharacter(player.Character) end

    links[#links + 1] = Input.InputBegan:Connect(function(inputObject)
        if Input:GetFocusedTextBox() or menuOpen() then return end
        if Settings.Get("jumpBug") and Settings.Get("jumpBugMode") == "Toggle"
            and inputMatches(inputObject, "jumpBugKey", "V") then
            jumpBugToggleActive = not jumpBugToggleActive
        end
        if Settings.Get("edgeBug") and Settings.Get("edgeBugMode") == "Toggle"
            and inputMatches(inputObject, "edgeBugKey", "B") then
            edgeBugToggleActive = not edgeBugToggleActive
        end
    end)
    links[#links + 1] = Input.WindowFocusReleased:Connect(clearKeys)

    links[#links + 1] = Settings.Changed:Connect(function(key, value)
        if key == "snapTap" then refreshBinding() end
        if key == "jumpBug" and not value then jumpBugToggleActive = false; jbActiveUntil = 0 end
        if key == "edgeBug" and not value then edgeBugToggleActive = false; ebActive = false end
        if key == "moveRecorder" then
            if value and not recording then
                if playing then stopPlayback() end
                samples = {}
                recording = true
                recordClock, sampleClock = 0, 0
                pendingJump = false
                status = "Запись движения…"
            elseif not value and recording then
                recording = false
                status = "Записано: "
            end
        end
    end)

    local function movementStep(dt)
        if not humanoid or humanoid.Health <= 0 or not humanoid.Parent then
            updateMovementOverlays(os.clock())
            return
        end
        local open = menuOpen()
        local focused = Input:GetFocusedTextBox() ~= nil
        if open or focused then clearKeys() end
        local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
        local seated = humanoid.SeatPart ~= nil or humanoid.Sit

        -- Bankroll-style Auto Bhop: set Jump while the configured key is held and the
        -- humanoid is grounded. This does not perform custom speed/velocity boosting.
        if Settings.Get("autoBhop") and not open and not focused and not seated
            and inputHeld("bhopKey", "Space") and grounded then
            humanoid.Jump = true
        end

        if recording then
            recordClock += dt
            sampleClock += dt
            local interval = math.clamp(Settings.Get("recordInterval") or 0.10, 0.03, 0.5)
            if sampleClock >= interval and #samples < MAX_SAMPLES then
                sampleClock %= interval
                samples[#samples + 1] = {t = recordClock, move = humanoid.MoveDirection, jump = pendingJump}
                pendingJump = false
            elseif #samples >= MAX_SAMPLES then
                MovementAssist.StopRecording()
            end
        end

        if playing and not open then
            playbackClock += dt
            while playbackIndex <= #samples and samples[playbackIndex].t <= playbackClock do
                local sample = samples[playbackIndex]
                playbackMove = sample.move or Vector3.zero
                if sample.jump then
                    humanoid.Jump = true
                    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                end
                playbackIndex += 1
            end
            humanoid:Move(playbackMove, false)
            if playbackIndex > #samples then
                stopPlayback()
                status = "Воспроизведение завершено"
            end
        elseif Settings.Get("snapTap") and not open then
            local left = keyDown[Enum.KeyCode.A] == true
            local right = keyDown[Enum.KeyCode.D] == true
            local forward = keyDown[Enum.KeyCode.W] == true
            local back = keyDown[Enum.KeyCode.S] == true
            local horizontalConflict = left and right
            local verticalConflict = forward and back
            if horizontalConflict or verticalConflict then
                local x = (right and 1 or 0) - (left and 1 or 0)
                local z = (back and 1 or 0) - (forward and 1 or 0)
                if horizontalConflict then
                    if Settings.Get("snapMode") == "LastInputWins" then
                        x = lastHorizontal == Enum.KeyCode.A and -1 or (lastHorizontal == Enum.KeyCode.D and 1 or 0)
                    else
                        x = 0
                    end
                end
                if verticalConflict then z = 0 end
                local camera = workspace.CurrentCamera
                if camera then
                    local look = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
                    local rightVector = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
                    if look.Magnitude > 0 then look = look.Unit end
                    if rightVector.Magnitude > 0 then rightVector = rightVector.Unit end
                    local direction = rightVector * x + look * -z
                    if direction.Magnitude > 1 then direction = direction.Unit end
                    humanoid:Move(direction, false)
                end
            end
        end
        lastGrounded = grounded
        updateMovementOverlays(os.clock())
    end

    RunService:BindToRenderStep(RENDER_STEP, Enum.RenderPriority.Input.Value + 1, movementStep)
    renderBound = true
    heartbeatConnection = RunService.Heartbeat:Connect(jumpBugEdgeBugStep)
    refreshBinding()

    function MovementAssist.Destroy()
        stopPlayback()
        if bound then CAS:UnbindAction(ACTION); bound = false end
        if renderBound then RunService:UnbindFromRenderStep(RENDER_STEP); renderBound = false end
        if heartbeatConnection then heartbeatConnection:Disconnect(); heartbeatConnection = nil end
        if stateConnection then stateConnection:Disconnect(); stateConnection = nil end
        if charAddedConnection then charAddedConnection:Disconnect(); charAddedConnection = nil end
        if charRemovedConnection then charRemovedConnection:Disconnect(); charRemovedConnection = nil end
        if charChildAdded then charChildAdded:Disconnect(); charChildAdded = nil end
        if charChildRemoved then charChildRemoved:Disconnect(); charChildRemoved = nil end
        clearKeys()
        for _, connection in ipairs(links) do connection:Disconnect() end
        links = {}
        if overlayGui then overlayGui:Destroy(); overlayGui = nil end
        keyFrame, graphFrame, graphLabel, peakLabel, jbLabel, ebLabel = nil, nil, nil, nil, nil, nil
        table.clear(keyElements)
        table.clear(graphLines)
    end
end

-- Menu
local Menu = {}
do
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local Run=game:GetService("RunService")
    local actions=game:GetService("ContextActionService")
    local themes={
        Azure={"080B11","192530","09B8EC"}, Mono={"0F1013","25272C","DCE3EC"},
        Jade={"0A1110","192C28","56E7B0"}, Amber={"120F0A","30271D","FFC26D"},
        Violet={"100E18","2B2339","C197FF"}, Rose={"160F14","33222D","FF95B7"},
        Paper={"ECEFF3","D8DFE8","145787"},
    }
    local C={}
    local static=setmetatable({},{__mode="k"})
    local screen,window,veil,oldPointer,menuFxLayer
    local menuFxObjects={}
    local connections = {}
    local selectedTabIndex = 3
    local function palette()
        local set=themes[Settings.Get("theme")] or {Settings.Get("customBg"),Settings.Get("customPanel"),Settings.Get("customAccent")}
        local bg,rail,accent=Color3.fromHex(set[1]),Color3.fromHex(set[2]),Color3.fromHex(set[3])
        local function light(c) return .299*c.R+.587*c.G+.114*c.B>.54 end
        local white,dark=Color3.fromRGB(235,243,249),Color3.fromRGB(19,29,39)
        local ink=light(rail) and dark or white
        C.shell,C.rail,C.accent=bg,rail,accent
        C.row=bg:Lerp(rail,.51)
        C.edge=rail:Lerp(ink,.18)
        C.text,C.muted=ink,rail:Lerp(ink,.69)
        C.active=rail:Lerp(accent,.21)
    end
    palette()
    local function bindColor(object,prop,color)
        object[prop]=color
        for role,c in pairs(C) do
            if c==color then
                static[object]=static[object] or {}
                static[object][prop]=role
                return
            end
        end
    end
    local function pointer()
        Input.MouseBehavior=Enum.MouseBehavior.Default
        Input.MouseIconEnabled=true
        local mouse=Players.LocalPlayer:GetMouse()
        if mouse.Icon~="" then mouse.Icon="" end
    end
    local function capture(open)
        if open and not oldPointer then
            oldPointer={mode=Input.MouseBehavior,icon=Input.MouseIconEnabled,image=Players.LocalPlayer:GetMouse().Icon,
                flag=playerScripts:GetAttribute("NeonMenuOpen")}
            playerScripts:SetAttribute("NeonMenuOpen",true)
            actions:BindActionAtPriority("NeonVisualsMenuRight",function() return Enum.ContextActionResult.Sink end,
                false,Enum.ContextActionPriority.High.Value+10,Enum.UserInputType.MouseButton2)
            pointer()
            Run:BindToRenderStep("NeonVisualsMenuCursor",Enum.RenderPriority.Last.Value+1,pointer)
        elseif not open and oldPointer then
            Run:UnbindFromRenderStep("NeonVisualsMenuCursor")
            actions:UnbindAction("NeonVisualsMenuRight")
            Input.MouseBehavior=Enum.MouseBehavior.Default
            Input.MouseIconEnabled=true
            Players.LocalPlayer:GetMouse().Icon=""
            playerScripts:SetAttribute("NeonMenuOpen",oldPointer.flag)
            oldPointer=nil
        end
    end

    local function box(parent, class, name, color)
        local result = Instance.new(class)
        result.Name = name
        result.BorderSizePixel = 0
        if color then bindColor(result,"BackgroundColor3",color) else result.BackgroundTransparency = 1 end
        result.Parent = parent
        return result
    end

    local function round(object, pixels)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, pixels)
        corner.Parent = object
    end

    local function stroke(object, color)
        local line = Instance.new("UIStroke")
        line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        bindColor(line,"Color",color)
        line.Thickness = 1
        line.Parent = object
    end

    local function textObject(parent, class, caption, size, color, background)
        local text = box(parent, class, class, background)
        text.Text = L(caption)
        text.Font = Enum.Font.GothamMedium
        text.TextSize = size
        bindColor(text,"TextColor3",color)
        if class == "TextButton" then
            text.AutoButtonColor=false
            text.Activated:Connect(Audio.Click)
        end
        return text
    end

    local function place(object, x, y, width, height)
        object.Position = UDim2.fromOffset(x, y)
        object.Size = UDim2.fromOffset(width, height)
    end

    local function formatValue(field, value)
        if field.unit == "clock" then
            return string.format("%02d:%02d", math.floor(value), math.floor(value % 1 * 60 + 0.5))
        elseif field.unit == "%" then
            return string.format("%d%%", math.floor(value * 100 + 0.5))
        end
        return tostring(value) .. L(field.unit or "")
    end

    function Menu.SetOpen(open)
        if not screen then Menu.Start() end
        if window.Visible==open then return end
        if not open then
            local focus=Input:GetFocusedTextBox()
            if focus and focus:IsDescendantOf(window) then focus:ReleaseFocus() end
        end
        window.Visible,veil.Visible=open,open
        capture(open)
    end

    function Menu.IsOpen() return window ~= nil and window.Visible end

    function Menu.Start()
        if screen then return end
        local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
        if screen then return end
        screen = Instance.new("ScreenGui")
        screen.Name = "NeonVisualsMenu"
        screen.ResetOnSpawn = false
        screen.DisplayOrder = 400
        screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        screen.Parent = playerGui
        local root = box(screen, "Frame", "Bounds")
        root.Size = UDim2.fromScale(1, 1)
        veil=box(root,"TextButton","ModalSurface")
        veil.Text,veil.AutoButtonColor,veil.Modal,veil.Active="",false,true,true
        veil.Size,veil.ZIndex,veil.Visible=UDim2.fromScale(1,1),1,false
        window = box(root, "Frame", "Panel", C.shell)
        window.ZIndex=2
        window.Active = true
        window.Visible = false
        window.ClipsDescendants=true
        round(window, 3)
        menuFxLayer=box(window,"Frame","MenuWeatherFX")
        menuFxLayer.Position,menuFxLayer.Size=UDim2.fromScale(0,0),UDim2.fromScale(1,1)
        menuFxLayer.ZIndex=1000
        menuFxLayer.Active=false
        menuFxLayer.Selectable=false
        menuFxLayer.ClipsDescendants=true
        menuFxLayer.Visible=false
        menuFxObjects={}
        local fxRandom=Random.new()
        local function addMenuParticle(kind)
            local object
            if kind=="Snow" then
                -- Rounded UI dots avoid missing-font-glyph squares on any platform.
                object=Instance.new("Frame")
                object.BorderSizePixel=0
                object.BackgroundColor3=Color3.fromRGB(232,246,255)
                object.BackgroundTransparency=fxRandom:NextNumber(0.18,0.42)
                local diameter=fxRandom:NextInteger(3,7)
                object.Size=UDim2.fromOffset(diameter,diameter)
                local corner=Instance.new("UICorner")
                corner.CornerRadius=UDim.new(1,0)
                corner.Parent=object
                local outline=Instance.new("UIStroke")
                outline.Color=Color3.fromRGB(190,224,246)
                outline.Transparency=0.72
                outline.Thickness=0.6
                outline.Parent=object
            else
                object=Instance.new("Frame")
                object.BorderSizePixel=0
                object.BackgroundColor3=Color3.fromRGB(207,231,250)
                object.BackgroundTransparency=0.16
                object.Size=UDim2.fromOffset(fxRandom:NextInteger(2,3),fxRandom:NextInteger(18,30))
                object.Rotation=18
            end
            object.Active=false
            object.Selectable=false
            object.ZIndex=1001
            object.Parent=menuFxLayer
            table.insert(menuFxObjects,{
                object=object,kind=kind,x=fxRandom:NextNumber(0,850),y=fxRandom:NextNumber(0,520),
                speed=kind=="Snow" and fxRandom:NextNumber(22,42) or fxRandom:NextNumber(360,540),
                drift=kind=="Snow" and fxRandom:NextNumber(-10,10) or fxRandom:NextNumber(22,46),
                phase=fxRandom:NextNumber(0,math.pi*2),
            })
        end
        for _=1,26 do addMenuParticle("Snow") end
        for _=1,58 do addMenuParticle("Rain") end
        stroke(window, C.edge)
        local nav = box(window, "Frame", "Tabs", C.rail)
        local logo=textObject(nav,"TextLabel","NEON VISUALS",18,C.text)
        logo.Font,logo.TextXAlignment=Enum.Font.GothamBlack,Enum.TextXAlignment.Left
        local cap=textObject(nav,"TextLabel","ВИЗУАЛЫ",10,C.muted)
        cap.TextXAlignment=Enum.TextXAlignment.Left
        local footer=textObject(nav,"TextLabel","PC   /   INSERT",10,C.muted)
        footer.TextXAlignment=Enum.TextXAlignment.Left
        local header=box(window,"Frame","Toolbar",C.shell)
        header.Active=true
        local line=box(header,"Frame","Rule",C.edge)
        line.Position,line.Size=UDim2.new(0,0,1,-1),UDim2.new(1,0,0,1)
        local save=textObject(header,"TextButton","Сохранить",11,C.text,C.row)
        place(save,11,10,80,25); round(save,3); stroke(save,C.edge)
        local title=textObject(header,"TextLabel","",12,C.text)
        title.TextXAlignment=Enum.TextXAlignment.Left
        place(title,103,9,145,27)
        local hint=textObject(header,"TextLabel","INS  /  R SHIFT",10,C.muted)
        hint.Position,hint.Size=UDim2.new(1,-143,0,10),UDim2.fromOffset(97,24)
        local close=textObject(header,"TextButton","×",20,C.muted)
        close.Position,close.Size=UDim2.new(1,-39,0,6),UDim2.fromOffset(30,32)
        local grip=textObject(window,"TextButton","◢",15,C.muted)
        grip.Name,grip.Position,grip.Size="Resize",UDim2.new(1,-22,1,-20),UDim2.fromOffset(20,18)
        local function column(name)
            local list = box(window, "ScrollingFrame", name)
            list.ScrollBarThickness = 4
            bindColor(list,"ScrollBarImageColor3",C.edge)
            list.ScrollingDirection = Enum.ScrollingDirection.Y
            list.CanvasSize = UDim2.fromOffset(0,0)
            list.AutomaticCanvasSize = Enum.AutomaticSize.Y
            list.ClipsDescendants = true
            local layout = Instance.new("UIListLayout")
            layout.SortOrder, layout.Padding, layout.Parent = Enum.SortOrder.LayoutOrder, UDim.new(0,1), list
            return list
        end
        local first, second = column("Controls"), column("MoreControls")
        local scroll, wide = first, false
        local activeTab = selectedTabIndex
        local tabs, rows, repaint = {}, {}, {}
        local drag,closeChoice,geometry,exportProfile,statusLabel
        local function stopDrag()
            drag = nil
            first.ScrollingEnabled, second.ScrollingEnabled = true, true
        end
        local function setSlider(x)
            local field, track = drag.field, drag.track
            local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            if field.key == "hour" then Settings.Set("customTime", true) end
            if field.key == "bloomPower" then Settings.Set("bloom", true) end
            if field.key == "haze" or field.key == "cloudCover" then Settings.Set("manualAir", true) end
            if field.key == "fov" then Settings.Set("customFov", true) end
            if field.key == "cameraDistance" then Settings.Set("thirdPerson", true) end
            if field.key == "focus" then Settings.Set("dof", true) end
            Settings.Set(field.key, field.low + (field.high - field.low) * alpha)
        end
        local function collapse()
            if closeChoice then closeChoice() end
        end
        local function newRow(order, height)
            local row = box(scroll, "Frame", "Row", C.row)
            row.LayoutOrder = order
            row.Size = UDim2.new(1, -7, 0, height)
            table.insert(rows, row)
            return row
        end
        local function makeControl(field, order)
            local isSlider = field.kind == "slider"
            local isEntry=field.kind=="entry"
            local height=isEntry and 56 or (isSlider and 46 or 34)
            local row = newRow(order, height)
            row.Name = field.key
            local label = textObject(row, "TextLabel", field.label, 12, C.text)
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.TextWrapped = true
            label.Position = UDim2.fromOffset(10, 0)
            local right = field.kind == "choice" and 132 or (isSlider and 70 or 48)
            label.Size = UDim2.new(1, -right, 0, (isSlider or isEntry) and 24 or height)
            if field.kind == "toggle" then
                local button = textObject(row, "TextButton", "", 12, C.text)
                button.Size = UDim2.fromScale(1, 1)
                local pill = box(button, "Frame", "Switch", C.edge)
                pill.Position = UDim2.new(1, -37, 0.5, -6)
                pill.Size = UDim2.fromOffset(26, 12)
                round(pill, 6)
                local dot = box(pill, "Frame", "Thumb", C.text)
                dot.Size = UDim2.fromOffset(10, 10)
                round(dot, 5)
                repaint[field.key] = function()
                    local on = Settings.Get(field.key)
                    pill.BackgroundColor3 = on and C.active or C.edge
                    dot.BackgroundColor3 = on and C.accent or C.muted
                    dot.Position = UDim2.fromOffset(on and 15 or 1,1)
                end
                button.Activated:Connect(function() Settings.Set(field.key, not Settings.Get(field.key)) end)
            elseif isSlider then
                local number = textObject(row, "TextLabel", "", 13, C.accent)
                number.TextXAlignment = Enum.TextXAlignment.Right
                number.Position = UDim2.new(1, -90, 0, 0)
                number.Size = UDim2.fromOffset(76, 24)
                local button = textObject(row, "TextButton", "", 12, C.text)
                button.Position = UDim2.fromOffset(12, 21)
                button.Size = UDim2.new(1, -24, 0, 23)
                local track = box(button, "Frame", "Track", C.edge)
                track.Position = UDim2.new(0, 0, 0.5, -2)
                track.Size = UDim2.new(1, 0, 0, 4)
                round(track, 2)
                local fill = box(track, "Frame", "Fill", C.accent)
                round(fill, 2)
                local dot = box(track, "Frame", "Thumb", C.text)
                dot.AnchorPoint = Vector2.new(0.5, 0.5)
                dot.Size = UDim2.fromOffset(9, 9)
                round(dot, 6)
                repaint[field.key] = function()
                    local value = Settings.Get(field.key)
                    local alpha = (value - field.low) / (field.high - field.low)
                    fill.Size = UDim2.fromScale(alpha, 1)
                    dot.Position = UDim2.fromScale(alpha, 0.5)
                    number.Text = formatValue(field, value)
                end
                button.InputBegan:Connect(function(input)
                    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
                    collapse()
                    drag = {input = input, field = field, track = track}
                    row.Parent.ScrollingEnabled = false
                    setSlider(input.Position.X)
                end)
            elseif isEntry then
                local input=textObject(row,"TextBox","",11,C.text,C.shell)
                input.Position,input.Size=UDim2.fromOffset(10,25),UDim2.new(1,-20,0,23)
                input.TextXAlignment,input.ClearTextOnFocus,input.ClipsDescendants=Enum.TextXAlignment.Left,false,true
                input.PlaceholderText=L(({asset="123456789  /  ссылка Roblox",hex="RRGGBB",frames="123@100,456@100"})[field.format] or "")
                bindColor(input,"PlaceholderColor3",C.muted)
                round(input,2); stroke(input,C.edge)
                repaint[field.key]=function()
                    if not input:IsFocused() then input.Text=Settings.Get(field.key) end
                end
                input.Focused:Connect(Audio.Click)
                input.FocusLost:Connect(function()
                    if not Settings.Set(field.key,input.Text) then
                        label.Text=L(field.label).."  ·  "..L("проверь формат")
                    else
                        label.Text=L(field.label)
                        if field.format=="hex" then Settings.Set("theme","Custom") end
                    end
                    input.Text=Settings.Get(field.key)
                end)
            else
                local selector = textObject(row, "TextButton", "", 12, C.accent, C.rail)
                selector.Position = UDim2.new(1, -122, 0, 5)
                selector.Size = UDim2.fromOffset(112, 24)
                round(selector, 2)
                local list = box(row, "Frame", "Options", C.rail)
                list.Visible = false
                list.Position = UDim2.new(1, -122, 0, height - 2)
                list.Size = UDim2.fromOffset(112, #field.options * 25)
                round(list, 2)
                local choices = {}
                local function hide()
                    list.Visible = false
                    row.Size = UDim2.new(1, -7, 0, height)
                    closeChoice = nil
                end
                for idx, option in ipairs(field.options) do
                    local pick = textObject(list, "TextButton", option[2], 12, C.text)
                    place(pick, 0, (idx - 1) * 25, 112, 25)
                    choices[option[1]] = pick
                    pick.Activated:Connect(function() Settings.Set(field.key, option[1]); hide() end)
                end
                selector.Activated:Connect(function()
                    local wasOpen = list.Visible
                    collapse()
                    if not wasOpen then
                        list.Visible = true
                        row.Size = UDim2.new(1, -7, 0, height + #field.options * 25 + 4)
                        closeChoice = hide
                    end
                end)
                repaint[field.key] = function()
                    local value = Settings.Get(field.key)
                    for key, pick in pairs(choices) do
                        pick.TextColor3 = key == value and C.accent or C.muted
                        if key == value then selector.Text = pick.Text .. "   ▾" end
                    end
                end
            end
            repaint[field.key]()
        end

        local function addProfile(order)
            local row = newRow(order, 124)
            local status = textObject(row, "TextLabel", "Профиль", 13, C.text)
            status.TextXAlignment = Enum.TextXAlignment.Left
            status.Position = UDim2.fromOffset(13, 4)
            status.Size = UDim2.new(1, -26, 0, 25)
            local code = textObject(row, "TextBox", "", 12, C.text, C.rail)
            code.PlaceholderText = L("Код профиля")
            code.ClearTextOnFocus = false
            code.TextXAlignment = Enum.TextXAlignment.Left
            code.ClipsDescendants = true
            code.Position = UDim2.fromOffset(13, 32)
            code.Size = UDim2.new(1, -26, 0, 34)
            round(code, 4)
            local export = textObject(row, "TextButton", "Экспорт", 13, C.accent, C.active)
            place(export, 13, 76, 94, 35)
            round(export, 5)
            local import = textObject(row, "TextButton", "Применить", 13, C.text, C.rail)
            place(import, 115, 76, 103, 35)
            round(import, 5)
            exportProfile=function()
                code.Text = Settings.Export()
                code:CaptureFocus()
                code.CursorPosition = #code.Text + 1
                code.SelectionStart = 1
                status.Text = L("Профиль · скопируй код")
            end
            export.Activated:Connect(exportProfile)
            import.Activated:Connect(function()
                status.Text = L(Settings.Import(code.Text) and "Профиль применён" or "Проверь код профиля")
            end)
        end

        local sections = {
            {"Кольца", "Шлейфы и модели", 3}, {"Подсветка и подпись", "Оформление и указатели", 5},
            {"Трассеры", "Снаряды и зоны", 5}, {"Прицел и экран", "Камера и модель в руках", 5},
            {"Свет и атмосфера", "Оптика и погода", 7}, {"Палитра", "Акцент и звук", 3},
            {"Инструменты движения", "Запись", 23},
        }
        local function heading(caption, order)
            local label = textObject(scroll,"TextLabel","   "..caption,13,C.text,C.row)
            label.Font=Enum.Font.GothamBold
            label.Size, label.TextXAlignment, label.LayoutOrder = UDim2.new(1,-7,0,33), Enum.TextXAlignment.Left, order
            local rule=box(label,"Frame","Rule",C.edge)
            rule.Position,rule.Size=UDim2.new(0,9,1,-1),UDim2.new(1,-18,0,1)
            table.insert(rows,label)
        end
        local function statusAt(order)
            statusLabel=textObject(scroll,"TextLabel","",11,C.muted,C.row)
            statusLabel.TextWrapped=true
            statusLabel.Size,statusLabel.LayoutOrder=UDim2.new(1,-7,0,43),order
            table.insert(rows,statusLabel)
        end
        local function refreshStatus()
            if statusLabel then
                statusLabel.Text = L(activeTab == 7 and MovementAssist.Status() or "Готово")
            end
        end
        local function actionRow(order, caption, callback, alt, altCallback)
            local row = newRow(order,42)
            local function button(text, x, width, fn)
                local b = textObject(row,"TextButton",text,12,C.accent,C.active)
                b.Position,b.Size = UDim2.new(x,5,0,4),UDim2.new(width,-10,0,34)
                round(b,5)
                b.Activated:Connect(fn)
            end
            button(caption,0,alt and 0.5 or 1,callback)
            if alt then button(alt,0.5,0.5,altCallback) end
        end
        local function libraryRow(order,name,use,remove,previewId)
            local row=newRow(order,42)
            local left=10
            if previewId then
                local thumb=box(row,"ImageLabel","Preview",C.edge)
                thumb.Position,thumb.Size=UDim2.fromOffset(5,4),UDim2.fromOffset(34,34)
                thumb.Image=previewId
                thumb.ScaleType=Enum.ScaleType.Crop
                thumb.ZIndex=2
                left=45
            end
            local label=textObject(row,"TextLabel",name,12,C.text)
            label.TextXAlignment=Enum.TextXAlignment.Left
            label.TextTruncate=Enum.TextTruncate.AtEnd
            label.Position=UDim2.fromOffset(left,0)
            label.Size=UDim2.new(1,remove and -140-left or -106-left,1,0)
            local function button(text,x,width,fn)
                local b=textObject(row,"TextButton",text,12,C.accent,C.active)
                b.Position,b.Size=UDim2.new(1,x,0,4),UDim2.fromOffset(width,34)
                round(b,5)
                b.Activated:Connect(fn)
            end
            button("Применить",remove and -128 or -94,84,use)
            if remove then button("×",-40,34,remove) end
        end
        local function scenePreview(area)
            local cam = workspace.CurrentCamera
            if not cam then return end
            Menu.SetOpen(false)
            local cf = cam.CFrame
            local origin = cf.Position + cf.LookVector*2.5 + cf.RightVector*0.9 - Vector3.yAxis*0.5
            local finish = cf.Position + cf.LookVector*17
            if area then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                local char = Players.LocalPlayer.Character
                params.FilterDescendantsInstances = char and {char} or {}
                local surface = workspace:Raycast(finish+Vector3.yAxis*5,-Vector3.yAxis*80,params)
                local target = surface and surface.Position or finish
                local points = {}
                for i = 0, 12 do
                    local t = i/12
                    points[i+1] = origin:Lerp(target,t)+Vector3.yAxis*(3.2*math.sin(t*math.pi))
                end
                Zones.Trajectory(points,2)
                Zones.Area(target,5,4,L("Демо-зона"),surface and surface.Normal)
            else
                Combat.Shot(origin,finish,-cf.LookVector)
            end
        end
        local function selectTab(index)
            collapse()
            stopDrag()
            for _, row in ipairs(rows) do row:Destroy() end
            rows,repaint,activeTab,exportProfile,statusLabel={},{},index,nil,nil
            selectedTabIndex = index
            for i, tab in ipairs(tabs) do
                tab.BackgroundColor3 = i == index and C.active or C.rail
                tab.TextColor3 = i == index and C.text or C.muted
                tab.ActiveMark.Visible = i == index
                tab.NavIcon.TextColor3 = i == index and C.accent or C.muted
            end
            local group = Settings.Groups[index]
            title.Text=L(group.title)
            scroll = first
            if index == #Settings.Groups then
                addProfile(1)
            else
                local section = sections[index]
                heading(section[1],0)
                for order, field in ipairs(group.controls) do
                    if order == section[3]+1 then
                        scroll = wide and second or first
                        heading(section[2],order*10-1)
                    end
                    makeControl(field,order*10)
                end
                if index==1 then actionRow(1000,"Послушать клавиатуру",function() Audio.Key(false,true) end)
                elseif index == 3 then
                    actionRow(1000,"Пример выстрела",function() scenePreview(false) end,"Пример зоны",function() scenePreview(true) end)
                elseif index == 5 then actionRow(1000,"Вернуть мир карты",World.Map)
                elseif index == 7 then
                    statusAt(1010)
                    actionRow(1020,"Воспроизвести запись",function() Menu.SetOpen(false); MovementAssist.StartPlayback(); refreshStatus() end,
                        "Остановить",function() MovementAssist.Stop(); refreshStatus() end)
                    actionRow(1060,"Очистить запись",function() MovementAssist.Clear(); refreshStatus() end)
                end
            end
            refreshStatus()
            first.CanvasPosition, second.CanvasPosition = Vector2.zero, Vector2.zero
        end
        local icons={"↟","◇","⌖","◎","☼","◈","M","≡"}
        for i, group in ipairs(Settings.Groups) do
            local tab = textObject(nav, "TextButton", "       "..group.title, 12, C.muted, C.rail)
            tab.TextXAlignment=Enum.TextXAlignment.Left
            round(tab, 2)
            local icon=textObject(tab,"TextLabel",icons[i],15,C.accent)
            icon.Name,icon.Position,icon.Size="NavIcon",UDim2.fromOffset(4,0),UDim2.new(0,21,1,0)
            local mark = box(tab,"Frame","ActiveMark",C.accent)
            mark.AnchorPoint, mark.Position, mark.Size = Vector2.new(0,0.5), UDim2.new(0,0,0.5,0), UDim2.fromOffset(2,16)
            tabs[i] = tab
            tab.Activated:Connect(function() selectTab(i) end)
        end
        local px,py,width,height
        local function resize()
            local viewport = root.AbsoluteSize
            if viewport.X < 32 or viewport.Y < 32 then return end
            local maxW,maxH=viewport.X-8,viewport.Y-8
            width=math.clamp(width or math.min(894,maxW),math.min(540,maxW),maxW)
            height=math.clamp(height or math.min(542,maxH),math.min(350,maxH),maxH)
            px=math.clamp(px or (viewport.X-width)/2,4,viewport.X-width-4)
            py=math.clamp(py or (viewport.Y-height)/2,4,viewport.Y-height-4)
            place(window,math.floor(px),math.floor(py),math.floor(width),math.floor(height))
            local railWidth=width<620 and 119 or 150
            local y=55
            local bodyHeight=math.max(1,height-y-20)
            place(nav,0,0,railWidth,height)
            place(header,railWidth,0,math.max(1,width-railWidth),45)
            place(logo,12,7,railWidth-16,32); logo.TextSize=railWidth<130 and 14 or 18
            place(cap,12,46,railWidth-18,17)
            place(footer,13,height-29,railWidth-18,17)
            local slot=math.min(35, math.max(19,(height-100)/#tabs))
            for i, tab in ipairs(tabs) do place(tab,5,68+(i-1)*slot,railWidth-10,slot-2) end
            hint.Visible = width > 540
            local split = width >= 744
            local left = railWidth+11
            local available = math.max(1,width-left-4)
            local columnWidth = split and (available-8)/2 or available
            place(first,left,y,columnWidth,bodyHeight)
            place(second,left+columnWidth+8,y,columnWidth,bodyHeight)
            second.Visible = split
            if wide ~= split then wide = split; selectTab(activeTab) end
        end
        local function beginGeometry(kind,input)
            if input.UserInputType~=Enum.UserInputType.MouseButton1 or not width then return end
            if kind=="move" then
                local x=input.Position.X-header.AbsolutePosition.X
                if (x>=8 and x<=94) or x>=header.AbsoluteSize.X-42 then return end
            end
            collapse(); stopDrag()
            geometry={kind=kind,x=input.Position.X,y=input.Position.Y,px=px,py=py,w=width,h=height}
        end
        header.InputBegan:Connect(function(input) beginGeometry("move",input) end)
        grip.InputBegan:Connect(function(input) beginGeometry("size",input) end)
        save.Activated:Connect(function()
            selectTab(#Settings.Groups)
            if exportProfile then exportProfile() end
        end)
        close.Activated:Connect(function() Menu.SetOpen(false) end)
        window:GetPropertyChangedSignal("Visible"):Connect(function()
            if not window.Visible then
                geometry=nil; collapse(); stopDrag()
                if oldPointer then capture(false) end
                Input.MouseBehavior=Enum.MouseBehavior.Default
                Input.MouseIconEnabled=true
            end
        end)
        root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
        table.insert(connections, Input.InputBegan:Connect(function(input, processed)
            if not processed and not Input:GetFocusedTextBox() and (input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.Insert) then
                Menu.SetOpen(not window.Visible)
            end
        end))
        table.insert(connections, Input.InputChanged:Connect(function(input)
            if input.UserInputType~=Enum.UserInputType.MouseMovement then return end
            if geometry then
                local dx,dy=input.Position.X-geometry.x,input.Position.Y-geometry.y
                if geometry.kind=="move" then px,py=geometry.px+dx,geometry.py+dy
                else width,height=geometry.w+dx,geometry.h+dy end
                resize()
            elseif drag then setSlider(input.Position.X)
            end
        end))
        table.insert(connections, Input.InputEnded:Connect(function(input)
            if input.UserInputType==Enum.UserInputType.MouseButton1 then geometry=nil end
            if drag and (input == drag.input or (input.UserInputType == Enum.UserInputType.MouseButton1 and drag.input.UserInputType == input.UserInputType)) then
                stopDrag()
            end
        end))
        table.insert(connections, Input.WindowFocusReleased:Connect(function() geometry=nil; stopDrag() end))
        table.insert(connections, Settings.Changed:Connect(function(key)
            if key=="theme" or key=="customBg" or key=="customPanel" or key=="customAccent" then
                palette()
                for object,props in pairs(static) do
                    if object.Parent then for prop,role in pairs(props) do object[prop]=C[role] end end
                end
                for i,tab in ipairs(tabs) do
                    tab.BackgroundColor3=i==activeTab and C.active or C.rail
                    tab.TextColor3=i==activeTab and C.text or C.muted
                    tab.NavIcon.TextColor3=i==activeTab and C.accent or C.muted
                end
                for _,paint in pairs(repaint) do paint() end
            elseif key == "language" then
                task.defer(function()
                    if screen then
                        local wasOpen = window and window.Visible or false
                        Menu.Stop()
                        Menu.Start()
                        Menu.SetOpen(wasOpen)
                    end
                end)
            elseif repaint[key] then repaint[key]() end
        end))
        local statusTime=0
        local menuFxClock=0
        table.insert(connections,Run.Heartbeat:Connect(function(dt)
            if menuFxLayer then
                local snowOn=window.Visible and Settings.Get("menuSnow")
                local rainOn=window.Visible and Settings.Get("menuRain")
                menuFxLayer.Visible=snowOn or rainOn
                if menuFxLayer.Visible then
                    local bounds=menuFxLayer.AbsoluteSize
                    local width,height=math.max(1,bounds.X),math.max(1,bounds.Y)
                    menuFxClock=menuFxClock+dt
                    for _,particle in ipairs(menuFxObjects) do
                        local active=(particle.kind=="Snow" and snowOn) or (particle.kind=="Rain" and rainOn)
                        local object=particle.object
                        object.Visible=active
                        if active then
                            particle.y=particle.y+particle.speed*dt
                            particle.x=particle.x+particle.drift*dt
                            if particle.kind=="Snow" then
                                particle.x=particle.x+math.sin(menuFxClock*.8+particle.phase)*8*dt
                            end
                            if particle.y>height+10 then
                                particle.y=-10
                                particle.x=fxRandom:NextNumber(0,width)
                            end
                            if particle.x>width+16 then particle.x=-12 end
                            if particle.x< -16 then particle.x=width+12 end
                            object.Position=UDim2.fromOffset(particle.x,particle.y)
                        end
                    end
                end
            end
            if not window.Visible or not statusLabel then return end
            statusTime=statusTime+dt
            if statusTime>=.25 then statusTime=0; refreshStatus() end
        end))
        selectTab(activeTab)
        resize()
    end

    function Menu.Stop()
        capture(false)
        for _, connection in ipairs(connections) do connection:Disconnect() end
        connections = {}
        if screen then screen:Destroy() end
        screen,window,veil,menuFxLayer=nil,nil,nil,nil
        menuFxObjects={}
    end
end

-- Startup and local game events
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local current, childAdded, childRemoved, unbind, boundHumanoid, boundRoot, unbindWeapons

local function clearCharacter()
    if childAdded then childAdded:Disconnect() end
    if childRemoved then childRemoved:Disconnect() end
    if unbind then unbind() end
    if unbindWeapons then unbindWeapons(); unbindWeapons=nil end
    current, childAdded, childRemoved, unbind, boundHumanoid, boundRoot = nil, nil, nil, nil, nil, nil
end

local function bindCharacter(character)
    if current == character then return end
    clearCharacter()
    current = character
    unbindWeapons=Weapons.Bind(character)
    local function checkRig()
        if current ~= character then return end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local root = character:FindFirstChild("HumanoidRootPart")
        if humanoid == boundHumanoid and root == boundRoot then return end
        if unbind then unbind(); unbind = nil end
        boundHumanoid, boundRoot = humanoid, root
        if humanoid and root and root:IsA("BasePart") then unbind = Movement.BindCharacter(character, humanoid, root) end
    end
    childAdded = character.ChildAdded:Connect(checkRig)
    childRemoved = character.ChildRemoved:Connect(checkRig)
    checkRig()
end

local added = player.CharacterAdded:Connect(bindCharacter)
local removing = player.CharacterRemoving:Connect(function(character)
    if current == character then clearCharacter() end
end)
if player.Character then bindCharacter(player.Character) end

local lightingKeys = {preset=true, hour=true, customTime=true, bloom=true, bloomPower=true,
    manualAir=true, haze=true, cloudCover=true, sunRays=true, dof=true, focus=true}
local viewKeys = {customFov=true, fov=true, thirdPerson=true, cameraDistance=true}
local soundKeys={keyASMR=true,keyVolume=true,uiClick=true,uiVolume=true}
local changed = Settings.Changed:Connect(function(key)
    if lightingKeys[key] then World.Refresh(key == "preset") end
    if key == "weather" or key == "density" or key == "preset" then Particles.SetWeather(World.Weather()) end
    if key == "crosshair" or key == "reticleStyle" or key == "reticleSize" then Combat.RefreshCrosshair() end
    if key == "projectiles" then Combat.RefreshProjectiles() end
    if soundKeys[key] then Audio.Refresh() end
    if key=="preset" or key=="shader" or key=="shaderMix" then Finish.Refresh() end
    if key == "performance" then Combat.RefreshMeter() end
    if key == "paths" and not Settings.Get(key) then Zones.ClearPaths() end
    if viewKeys[key] then View.Refresh() end
end)
local switchedCamera = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    View.Refresh()
    Finish.Refresh()
end)
World.Refresh(false)
Finish.Refresh()
Particles.SetWeather(World.Weather())
View.Refresh()
Combat.RefreshCrosshair()
Combat.RefreshMeter()
Items.Start()
Menu.SetOpen(true)

local events = Instance.new("Folder")
events.Name = "NeonVisualEvents"
local function event(name, handler)
    local signal = Instance.new("BindableEvent")
    signal.Name = name
    signal.Event:Connect(handler)
    signal.Parent = events
end
local function optionalVector(value)
    return value == nil or typeof(value) == "Vector3"
end
event("Shot",Weapons.Shot)
event("Projectile", function(part)
    if typeof(part) == "Instance" and part:IsA("BasePart") then Combat.ProjectileTrail(part) end
end)
event("EndProjectile", function(part)
    if typeof(part) == "Instance" then Combat.EndProjectile(part) end
end)
event("Impact", function(p,n)
    if typeof(p) == "Vector3" and optionalVector(n) then Combat.Impact(p,n) end
end)
event("JumpCircle", function(p,n)
    if typeof(p) == "Vector3" and optionalVector(n) then Movement.JumpCircle(p,n) end
end)
event("LandingRipple", function(p,n)
    if typeof(p) == "Vector3" and optionalVector(n) then Movement.LandingRipple(p,n) end
end)
event("Burst", function(p,n,color,count)
    if typeof(p) == "Vector3" and optionalVector(n) then
        Particles.Burst(p,n,typeof(color) == "Color3" and color or nil,tonumber(count))
    end
end)
event("Trajectory", Zones.Trajectory)
event("Area", function(p,r,t,label,n)
    if optionalVector(n) then Zones.Area(p,r,t,label,n) end
end)
local pose = Instance.new("BindableFunction")
pose.Name = "ViewmodelPose"
pose.OnInvoke = function(base)
    if typeof(base) == "CFrame" then return View.Pose(base) end
    return base
end
pose.Parent = events
events.Parent = playerScripts

script.Destroying:Connect(function()
    added:Disconnect()
    removing:Disconnect()
    changed:Disconnect()
    switchedCamera:Disconnect()
    clearCharacter()
    MovementAssist.Destroy()
    Items.Stop()
    Particles.SetWeather("Off")
    Finish.Stop()
    World.Release()
    View.Stop()
    Zones.Stop()
    Audio.Stop()
    Combat.ClearHud()
    Menu.Stop()
    events:Destroy()
end)
