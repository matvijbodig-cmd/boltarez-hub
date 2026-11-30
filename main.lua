-- boltarez hub | LocalScript | StarterPlayerScripts
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

-- Настройки
local KEY = Enum.KeyCode.G
local JUMP_POWER = 80          -- сила прыжка (обычный ~50)
local STEPS = 10               -- сколько шагов пройти за прыжок
local STUDS_PER_STEP = 2.5     -- длина одного шага в стадах
local SPIN_SPEED = math.rad(1440) -- вращение: 4 оборота в секунду

local player = Players.LocalPlayer
local active = false
local connection = nil

-- Уведомление при запуске
task.spawn(function()
 for _ = 1, 10 do
  local ok = pcall(function()
   StarterGui:SetCore("SendNotification", {
    Title = "boltarez hub",
    Text = "Скрипт загружен!",
    Duration = 5,
   })
  end)
  if ok then break end
  task.wait(0.5)
 end
end)

local function stop(humanoid)
 if connection then
  connection:Disconnect()
  connection = nil
 end
 if humanoid then
  humanoid.AutoRotate = true
 end
 active = false
end

local function start()
 local character = player.Character
 if not character then return end
 local humanoid = character:FindFirstChildOfClass("Humanoid")
 local root = character:FindFirstChild("HumanoidRootPart")
 if not humanoid or not root or humanoid.Health <= 0 then return end
 if humanoid.FloorMaterial == Enum.Material.Air then return end -- прыгаем только с земли

 active = true
 humanoid.AutoRotate = false

 -- Направление фиксируется в момент нажатия
 local look = root.CFrame.LookVector
 local dir = Vector3.new(look.X, 0, look.Z).Unit

 -- Скорость вперёд считаем так, чтобы за время полёта пройти нужную дистанцию
 local airTime = 2 * JUMP_POWER / workspace.Gravity
 local speed = (STEPS * STUDS_PER_STEP) / airTime

 humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
 root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, JUMP_POWER, dir.Z * speed)

 local leftGround = false
 local elapsed = 0

 connection = RunService.Heartbeat:Connect(function(dt)
  if not root.Parent or humanoid.Health <= 0 then
   stop(humanoid)
   return
  end

  elapsed += dt
  local inAir = humanoid.FloorMaterial == Enum.Material.Air

  if inAir then
   leftGround = true
   -- держим скорость вперёд, вертикаль не трогаем (гравитация)
   local v = root.AssemblyLinearVelocity
   root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, v.Y, dir.Z * speed)
   -- быстрое вращение
   root.CFrame = root.CFrame * CFrame.Angles(0, SPIN_SPEED * dt, 0)
  elseif leftGround or elapsed > 1 then
   -- приземлились: всё выключаем
   stop(humanoid)
  end
 end)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
 if gameProcessed then return end -- не срабатывать при вводе в чат
 if input.KeyCode ~= KEY then return end
 if active then return end
 start()
end)

-- Сброс при респавне
player.CharacterAdded:Connect(function(character)
 local humanoid = character:WaitForChild("Humanoid")
 stop(humanoid)
end)
