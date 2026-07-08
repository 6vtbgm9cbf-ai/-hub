--// 必要なサービスのみ定義
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Player = Players.LocalPlayer

--// Pallet Magnet 用変数（スクリプト起動時は必ずオフ）
local sticking = false
local connectionMagnet = nil
local currentTargetMagnet = nil
local offsetCFrameMagnet = CFrame.new()

--// Pallet Magnet 用スキャン関数（既存のロジックを完全維持）
local function scanForPallet()
    local char = Player.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return nil end
    local hrpPos = char.HumanoidRootPart.Position
    local rayOrigin = hrpPos
    local rayDirection = Vector3.new(0, -15, 0)
    local raycastParams = RaycastParams.new()
    raycastParams.FilterDescendantsInstances = {char}
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    local result = workspace:Raycast(rayOrigin, rayDirection, raycastParams)
    
    if result and result.Instance then
        local hit = result.Instance
        if hit.Name:match("Pallet") or (hit.Parent and hit.Parent.Name:match("Pallet")) then
            return hit
        end
    end
    
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") and (v.Name:match("Pallet") or (v.Parent and v.Parent.Name:match("Pallet"))) then
            if (v.Position - hrpPos).Magnitude <= 15 then
                return v
            end
        end
    end
    return nil
end

--// Lキーによる吸着のオン・オフ切り替え
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    -- チャット入力中や他のGUI操作中の場合は処理しない
    if gameProcessed then return end

    -- Lキーが押された時のみ実行
    if input.KeyCode == Enum.KeyCode.L then
        if not sticking then
            -- 【吸着をオンにする処理】
            local char = Player.Character
            if not char or not char:FindFirstChild("HumanoidRootPart") then return end
            local hrp = char.HumanoidRootPart
            local target = scanForPallet()
            
            if target then
                currentTargetMagnet = target
                offsetCFrameMagnet = currentTargetMagnet.CFrame:ToObjectSpace(hrp.CFrame)
                sticking = true
                
                connectionMagnet = RunService.Heartbeat:Connect(function()
                    -- 敵に掴まれている（GrabLineが存在する）かどうかのチェック
                    local isGrabbed = char:FindFirstChild("GrabLine", true) ~= nil

                    -- 正常に吸着を維持できる条件（GrabLineがないことも条件に追加）
                    if sticking and currentTargetMagnet and currentTargetMagnet.Parent and char and char:FindFirstChild("HumanoidRootPart") and not isGrabbed then
                        
                        char.HumanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                        char.HumanoidRootPart.RotVelocity = Vector3.new(0, 0, 0)
                        
                        -- 【位置はパレットに追従し、向きはカメラ視点に同期】
                        local targetPosition = currentTargetMagnet.CFrame:PointToWorldSpace(offsetCFrameMagnet.Position)
                        local camera = workspace.CurrentCamera
                        local rotationCFrame = CFrame.new()
                        if camera then
                            -- カメラのY軸（左右）の回転角度だけを抽出
                            local _, yAngle, _ = camera.CFrame:ToEulerAnglesYXZ()
                            rotationCFrame = CFrame.fromEulerAnglesYXZ(0, yAngle, 0)
                        end
                        
                        char.HumanoidRootPart.CFrame = CFrame.new(targetPosition) * rotationCFrame
                        
                    else
                        -- 【解除処理】ターゲット消失、死亡、または「敵に掴まれた（GrabLine検出）」場合
                        if currentTargetMagnet and char and char:FindFirstChild("HumanoidRootPart") then
                            -- 解除時にパレットの速度と回転を引き継ぐ
                            char.HumanoidRootPart.Velocity = currentTargetMagnet.Velocity
                            char.HumanoidRootPart.RotVelocity = currentTargetMagnet.RotVelocity
                        end

                        sticking = false
                        currentTargetMagnet = nil
                        if connectionMagnet then 
                            connectionMagnet:Disconnect() 
                            connectionMagnet = nil 
                        end
                    end
                end)
            end
        else
            -- 【手動で吸着をオフにする処理】
            if currentTargetMagnet and Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then
                -- 解除時にパレットの速度と回転を引き継ぐ（既存ロジック維持）
                Player.Character.HumanoidRootPart.Velocity = currentTargetMagnet.Velocity
                Player.Character.HumanoidRootPart.RotVelocity = currentTargetMagnet.RotVelocity
            end
            
            sticking = false
            currentTargetMagnet = nil
            if connectionMagnet then 
                connectionMagnet:Disconnect() 
                connectionMagnet = nil 
            end
        end
    end
end)
