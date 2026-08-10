#!/data/data/com.termux/files/usr/bin/lua
-- Roblox Auto Rejoin for Termux (Lua 5.3)
-- Membuka deep link resmi Roblox; tidak memakai executor, injection, atau bypass.

local APP_NAME = "Roblox Rejoin Menu for Termux"
local CONFIG_DIR = (os.getenv("HOME") or ".") .. "/.config/roblox-rejoin-menu"
local CONFIG_FILE = CONFIG_DIR .. "/config.conf"

local config = {
  place_id = "",
  refresh_seconds = 90,
  app_package = "com.roblox.client",
}

local color = {
  cyan = "\27[0;36m",
  green = "\27[0;32m",
  yellow = "\27[1;33m",
  red = "\27[0;31m",
  gray = "\27[0;90m",
  white = "\27[0;37m",
  reset = "\27[0m",
}

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\\"'\\\"'") .. "'"
end

local function command_ok(command)
  local ok, _, code = os.execute(command)
  return ok == true or ok == 0 or code == 0
end

local function command_exists(name)
  return command_ok("command -v " .. shell_quote(name) .. " >/dev/null 2>&1")
end

local function sleep(seconds)
  command_ok("sleep " .. tostring(math.floor(seconds)))
end

local function pause()
  io.write("\n  Tekan Enter untuk kembali...")
  io.read("*l")
end

local function prompt(label)
  io.write(label)
  return io.read("*l") or ""
end

local function write_banner()
  command_ok("clear")
  io.write("\n")
  io.write(color.cyan .. "  M   M   OOO   CCCC H   H IIIII W   W\n" .. color.reset)
  io.write(color.cyan .. "  MM MM  O   O C     H   H   I   W   W\n" .. color.reset)
  io.write(color.cyan .. "  M M M  O   O C     HHHHH   I   W W W\n" .. color.reset)
  io.write(color.cyan .. "  M   M  O   O C     H   H   I   WW WW\n" .. color.reset)
  io.write(color.cyan .. "  M   M   OOO   CCCC H   H IIIII W   W\n" .. color.reset)
  io.write(color.gray .. "  Version 1.1.0 | " .. APP_NAME .. "\n\n" .. color.reset)
  io.write(color.gray .. "  --------------------------------------------------------\n\n" .. color.reset)
end

local function valid_place_id(value)
  return type(value) == "string" and value:match("^%d+$") ~= nil
end

local function valid_package_id(value)
  return type(value) == "string" and value:match("^[%w][%w%._]*$") ~= nil
end

local function parse_place_id(value)
  value = value or ""
  if valid_place_id(value) then
    return value
  end
  return value:match("roblox%.com/games/(%d+)")
end

local function load_config()
  local file = io.open(CONFIG_FILE, "r")
  if not file then
    return
  end

  for line in file:lines() do
    local key, value = line:match("^([A-Z_]+)=(.*)$")
    if key == "PLACE_ID" and valid_place_id(value) then
      config.place_id = value
    elseif key == "REFRESH_SECONDS" then
      local seconds = tonumber(value)
      if seconds and seconds >= 30 and seconds == math.floor(seconds) then
        config.refresh_seconds = seconds
      end
    elseif key == "APP_PACKAGE" and valid_package_id(value) then
      config.app_package = value
    end
  end
  file:close()
end

local function save_config()
  command_ok("mkdir -p " .. shell_quote(CONFIG_DIR))
  command_ok("chmod 700 " .. shell_quote(CONFIG_DIR))

  local temporary_file = CONFIG_FILE .. ".tmp"
  local file, err = io.open(temporary_file, "w")
  if not file then
    return false, err
  end

  file:write("PLACE_ID=", config.place_id, "\n")
  file:write("REFRESH_SECONDS=", tostring(config.refresh_seconds), "\n")
  file:write("APP_PACKAGE=", config.app_package, "\n")
  file:close()
  command_ok("chmod 600 " .. shell_quote(temporary_file))

  local renamed, rename_err = os.rename(temporary_file, CONFIG_FILE)
  if not renamed then
    return false, rename_err
  end
  return true
end

local function ensure_configured()
  if config.place_id == "" then
    io.write(color.yellow .. "  Belum ada Place ID. Pilih Setup terlebih dahulu.\n" .. color.reset)
    pause()
    return false
  end
  return true
end

local function setup_place()
  write_banner()
  io.write(color.cyan .. "  MASUKKAN PLACE\n" .. color.reset)
  io.write(color.gray .. "  Tempel Place ID atau URL game, contoh:\n" .. color.reset)
  io.write(color.gray .. "  https://www.roblox.com/games/123456789/Nama-Game\n\n" .. color.reset)

  local place_id = parse_place_id(prompt("  Place ID / URL: "))
  if not place_id then
    io.write(color.red .. "  Place ID/URL tidak valid.\n" .. color.reset)
    pause()
    return
  end

  config.place_id = place_id
  local interval = prompt("  Jeda rejoin tes dalam detik [" .. config.refresh_seconds .. "]: ")
  if interval ~= "" then
    local seconds = tonumber(interval)
    if seconds and seconds >= 30 and seconds == math.floor(seconds) then
      config.refresh_seconds = seconds
    else
      io.write(color.yellow .. "  Jeda minimal 30 detik. Nilai lama dipertahankan.\n" .. color.reset)
    end
  end

  local package_id = prompt("  Package Roblox [" .. config.app_package .. "]: ")
  if package_id ~= "" then
    if valid_package_id(package_id) then
      config.app_package = package_id
    else
      io.write(color.yellow .. "  Package ID tidak valid. Nilai lama dipertahankan.\n" .. color.reset)
    end
  end

  local saved, err = save_config()
  if saved then
    io.write(color.green .. "  Tersimpan: Place ID " .. config.place_id .. "\n" .. color.reset)
  else
    io.write(color.red .. "  Gagal menyimpan konfigurasi: " .. tostring(err) .. "\n" .. color.reset)
  end
  pause()
end

local function run_setup_step(label, command)
  io.write(color.cyan .. "\n  [SETUP] " .. label .. "\n" .. color.reset)
  if command_ok(command) then
    io.write(color.green .. "  Selesai.\n" .. color.reset)
    return true
  end
  io.write(color.red .. "  Gagal atau dibatalkan. Periksa output Termux di atas.\n" .. color.reset)
  return false
end

local function setup_termux_dependencies()
  write_banner()
  io.write(color.cyan .. "  SETUP TERMUX & DEPENDENSI\n" .. color.reset)
  io.write(color.gray .. "  Menu ini akan menjalankan:\n" .. color.reset)
  io.write(color.gray .. "  termux-setup-storage\n" .. color.reset)
  io.write(color.gray .. "  pkg update -y && pkg upgrade -y\n" .. color.reset)
  io.write(color.gray .. "  pkg install -y lua53 tsu python figlet android-tools sqlite git\n" .. color.reset)
  io.write(color.gray .. "  pip install pyfiglet rich\n\n" .. color.reset)
  io.write(color.yellow .. "  termux-setup-storage akan meminta izin penyimpanan Android.\n" .. color.reset)
  io.write(color.yellow .. "  tsu dipasang sesuai permintaan, tetapi skrip ini tidak memerlukan root.\n\n" .. color.reset)

  if prompt("  Jalankan instalasi? ketik YA: ") ~= "YA" then
    return
  end

  if not run_setup_step("Meminta izin penyimpanan Android", "termux-setup-storage") then
    pause()
    return
  end
  if not run_setup_step("Memperbarui daftar paket", "pkg update -y") then
    pause()
    return
  end
  if not run_setup_step("Memperbarui paket Termux", "pkg upgrade -y") then
    pause()
    return
  end
  if not run_setup_step(
    "Memasang Lua, Python, Android tools, dan Git",
    "pkg install -y lua53 tsu python figlet android-tools sqlite git"
  ) then
    pause()
    return
  end
  if not run_setup_step("Memasang pyfiglet dan rich", "pip install pyfiglet rich") then
    pause()
    return
  end

  io.write(color.green .. "\n  Semua dependensi berhasil diproses.\n" .. color.reset)
  pause()
end

local function open_game()
  if not ensure_configured() then
    return false
  end

  local deep_link = "roblox://placeId=" .. config.place_id
  local success = false

  -- am adalah cara utama di Android/Termux; package hanya dipakai bila valid.
  if command_exists("am") then
    success = command_ok(
      "am start -a android.intent.action.VIEW -d " .. shell_quote(deep_link)
        .. " -p " .. shell_quote(config.app_package) .. " >/dev/null 2>&1"
    )
    if not success then
      success = command_ok(
        "am start -a android.intent.action.VIEW -d " .. shell_quote(deep_link) .. " >/dev/null 2>&1"
      )
    end
  elseif command_exists("termux-open-url") then
    success = command_ok("termux-open-url " .. shell_quote(deep_link) .. " >/dev/null 2>&1")
  end

  if success then
    io.write(color.green .. "  Mencoba masuk langsung ke game Roblox...\n" .. color.reset)
  else
    io.write(color.red .. "  Deep link Roblox tidak dapat dibuka.\n" .. color.reset)
  end
  return success
end

local function open_fallback_link()
  if not ensure_configured() then
    return false
  end

  local game_url = "https://www.roblox.com/games/start?placeId=" .. config.place_id
  local success = false
  if command_exists("termux-open-url") then
    success = command_ok("termux-open-url " .. shell_quote(game_url) .. " >/dev/null 2>&1")
  elseif command_exists("am") then
    success = command_ok("am start -a android.intent.action.VIEW -d " .. shell_quote(game_url) .. " >/dev/null 2>&1")
  end

  if success then
    io.write(color.green .. "  Membuka tautan cadangan Roblox...\n" .. color.reset)
  else
    io.write(color.red .. "  Tautan cadangan tidak dapat dibuka.\n" .. color.reset)
  end
  return success
end

local function roblox_is_running()
  if not command_exists("pidof") or not valid_package_id(config.app_package) then
    return false
  end
  local process = io.popen("pidof " .. shell_quote(config.app_package) .. " 2>/dev/null", "r")
  if not process then
    return false
  end
  local output = process:read("*a")
  process:close()
  return output:match("%S") ~= nil
end

local function run_monitor()
  local check_interval = 5
  write_banner()
  if not ensure_configured() then
    return
  end
  if not command_exists("pidof") then
    io.write(color.red .. "  Perintah pidof tidak tersedia di perangkat ini.\n" .. color.reset)
    pause()
    return
  end

  io.write(color.cyan .. "  MONITOR ROBLOX & AUTO-OPEN\n" .. color.reset)
  io.write(color.gray .. "  Memeriksa proses Roblox setiap " .. check_interval .. " detik.\n" .. color.reset)
  io.write(color.yellow .. "  Monitor hanya mendeteksi aplikasi yang tertutup, bukan disconnect di dalam game.\n" .. color.reset)
  io.write(color.gray .. "  Hentikan kapan pun dengan Ctrl+C.\n\n" .. color.reset)
  if prompt("  Mulai monitor? ketik YA: ") ~= "YA" then
    return
  end

  while true do
    if roblox_is_running() then
      io.write(color.green .. "  [ONLINE] Roblox sedang berjalan.\n" .. color.reset)
    else
      io.write(color.yellow .. "  [TERTUTUP] Roblox tidak berjalan. Membuka game...\n" .. color.reset)
      open_game()
      sleep(10)
    end
    sleep(check_interval)
  end
end

local function run_auto_rejoin_test()
  write_banner()
  if not ensure_configured() then
    return
  end

  io.write(color.cyan .. "  AUTO-REJOIN TEST\n" .. color.reset)
  io.write(color.gray .. "  Membuka ulang halaman Place pada interval yang dipilih.\n" .. color.reset)
  io.write(color.yellow .. "  Gunakan hanya untuk menguji pengalaman milik Anda sendiri.\n" .. color.reset)
  io.write(color.gray .. "  Hentikan kapan pun dengan Ctrl+C.\n\n" .. color.reset)

  local input = prompt("  Jumlah rejoin (1-10) [3]: ")
  local cycles = input == "" and 3 or tonumber(input)
  if not cycles or cycles < 1 or cycles > 10 or cycles ~= math.floor(cycles) then
    io.write(color.red .. "  Jumlah harus 1 sampai 10.\n" .. color.reset)
    pause()
    return
  end
  if prompt("  Mulai? ketik YA: ") ~= "YA" then
    return
  end

  for cycle = 1, cycles do
    io.write("\n" .. color.cyan .. "  Rejoin " .. cycle .. " dari " .. cycles .. "\n" .. color.reset)
    open_game()
    if cycle < cycles then
      io.write(color.gray .. "  Menunggu " .. config.refresh_seconds .. " detik...\n" .. color.reset)
      sleep(config.refresh_seconds)
    end
  end
  io.write(color.green .. "\n  Sesi auto-rejoin selesai.\n" .. color.reset)
  pause()
end

local function show_help()
  write_banner()
  io.write(color.cyan .. "  BANTUAN\n" .. color.reset)
  io.write(color.gray .. "  - Skrip ini hanya membuka deep link resmi Roblox ke Place ID pilihan.\n" .. color.reset)
  io.write(color.gray .. "  - Termux tidak dapat membaca status koneksi di dalam aplikasi Roblox.\n" .. color.reset)
  io.write(color.gray .. "  - Monitor membuka game jika proses aplikasi telah tertutup.\n" .. color.reset)
  io.write(color.gray .. "  - Auto-rejoin test membuka ulang game berdasarkan timer, bukan mendeteksi kick.\n" .. color.reset)
  io.write(color.gray .. "  - Pastikan Roblox terpasang dan akun sudah masuk.\n" .. color.reset)
  io.write(color.gray .. "  - Untuk rejoin dari pengalaman Anda sendiri, gunakan TeleportService di Roblox Studio.\n" .. color.reset)
  pause()
end

load_config()

while true do
  write_banner()
  local place_label = config.place_id ~= "" and config.place_id or "belum diatur"
  io.write(color.cyan .. "What would you like to do?\n" .. color.reset)
  io.write(color.green .. " 1)" .. color.white .. " Setup Termux & Dependencies (First Run)\n" .. color.reset)
  io.write(color.green .. " 2)" .. color.white .. " Setup / Edit Configuration\n" .. color.reset)
  io.write(color.green .. " 3)" .. color.white .. " Join Game Now\n" .. color.reset)
  io.write(color.green .. " 4)" .. color.white .. " Monitor Roblox & Auto-Open\n" .. color.reset)
  io.write(color.green .. " 5)" .. color.white .. " Run Auto-Rejoin Test (Timer)\n" .. color.reset)
  io.write(color.green .. " 6)" .. color.white .. " Open Join Link (Fallback)\n" .. color.reset)
  io.write(color.green .. " 7)" .. color.white .. " Help & Information\n" .. color.reset)
  io.write(color.red .. " 8)" .. color.white .. " Exit\n\n" .. color.reset)
  io.write(color.gray .. " Place ID: " .. place_label .. " | Interval: " .. config.refresh_seconds .. " sec\n\n" .. color.reset)

  local choice = prompt(color.cyan .. "[?] Enter your choice [1-8]: " .. color.reset)
  if choice == "1" then
    setup_termux_dependencies()
  elseif choice == "2" then
    setup_place()
  elseif choice == "3" then
    write_banner()
    open_game()
    pause()
  elseif choice == "4" then
    run_monitor()
  elseif choice == "5" then
    run_auto_rejoin_test()
  elseif choice == "6" then
    write_banner()
    open_fallback_link()
    pause()
  elseif choice == "7" then
    show_help()
  elseif choice == "8" then
    os.exit(0)
  else
    io.write(color.red .. "  Pilihan tidak tersedia.\n" .. color.reset)
    sleep(1)
  end
end
