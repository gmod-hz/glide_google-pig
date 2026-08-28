AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_glide_car"
ENT.PrintName = "Google Pig Mount"
ENT.Author = "Kona疏"
ENT.AdminOnly = false

ENT.GlideCategory = "Google Pig"
ENT.IconOverride = "entities/psnm_pig_mount.png"
ENT.ChassisModel = "models/psnm/pig/pig.mdl"
ENT.MaxChassisHealth = 650
ENT.CanSwitchTurnSignals = false

DEFINE_BASECLASS( "base_glide_car" )

if Glide then
    Glide.AddSoundSet( "GooglePig.Horn", 95, 95, 110, {
        "psnm/pig/say1.wav",
        "psnm/pig/say2.wav",
        "psnm/pig/say3.wav"
    } )
end

function ENT:GetFirstPersonOffset( _, localEyePos )
    return localEyePos
end

function ENT:GetPlayerSitSequence( _seatIndex )
    return "sit_zen"
end

if CLIENT then
    ENT.CameraOffset = Vector( -135, 0, 55 )
    ENT.CameraAngleOffset = Angle( 8, 0, 0 )

    ENT.EngineSmokeStrips = {
        { offset = Vector( 18, 0, 28 ), angle = Angle( 75, 180, 0 ), width = 13 }
    }
    ENT.EngineSmokeMaxZVel = 65
    ENT.EngineFireOffsets = {
        { offset = Vector( 18, 0, 28 ), angle = Angle( 75, 0, 0 ), scale = 0.45 }
    }
    ENT.ExhaustOffsets = {}
    ENT.LightSprites = {}
    ENT.Headlights = {
        { offset = Vector( 27, 7, 17 ), angles = Angle( 8, 0, 0 ), fovScale = 0.65 },
        { offset = Vector( 27, -7, 17 ), angles = Angle( 8, 0, 0 ), fovScale = 0.65 }
    }
    ENT.PigEyeLightOffsets = {
        Vector( 27, 7, 27 ),
        Vector( 27, -7, 27 )
    }

    ENT.StartSound = "Glide.Engine.BikeStart1"
    ENT.StoppedSound = "Glide.Sanchez.EngineStop"
    ENT.HornSound = ""
    ENT.ExternalGearSwitchSound = ""
    ENT.InternalGearSwitchSound = ""

    ENT.PigStepSounds = {
        "psnm/pig/step1.wav",
        "psnm/pig/step2.wav",
        "psnm/pig/step3.wav",
        "psnm/pig/step4.wav",
        "psnm/pig/step5.wav"
    }

    ENT.PigHornSounds = {
        "psnm/pig/say1.wav",
        "psnm/pig/say2.wav",
        "psnm/pig/say3.wav"
    }

    local eyeGlowMaterial = Material( "sprites/light_glow02_add" )
    local eyeGlowColor = Color( 255, 235, 190, 235 )
    local eyeFlareColor = Color( 255, 205, 90, 220 )
    local pigDamageColor = Color( 255, 255, 255, 255 )

    local function GetPigDamageColor( ent )
        local health = ent.GetChassisHealth and ent:GetChassisHealth() or ent.MaxChassisHealth
        local healthFraction = math.Clamp( health / ent.MaxChassisHealth, 0, 1 )
        local damageFraction = 1 - healthFraction

        pigDamageColor.r = Lerp( damageFraction, 255, 253 )
        pigDamageColor.g = Lerp( damageFraction, 255, 99 )
        pigDamageColor.b = Lerp( damageFraction, 255, 99 )
        pigDamageColor.a = 255

        return pigDamageColor
    end

    function ENT:OnCreateEngineStream( stream )
        stream.offset = Vector( 0, 0, 18 )
        stream:LoadPreset( "sanchez" )
    end

    function ENT:CreatePigVisual()
        if IsValid( self.PigVisual ) then
            self.PigVisual:Remove()
        end

        self.PigVisual = ClientsideModel( self.ChassisModel )

        if IsValid( self.PigVisual ) then
            self.PigVisual:SetNoDraw( true )
            self.PigVisual:SetColor( color_white )
            self.PigIdleSeq = self.PigVisual:LookupSequence( "idle" )
            self.PigWalkSeq = self.PigVisual:LookupSequence( "walk" )
            self.PigEyesBodygroup = self.PigVisual:FindBodygroupByName( "eyes" )
            self.PigEyeBones = {
                self.PigVisual:LookupBone( "eye_r" ),
                self.PigVisual:LookupBone( "eye_l" )
            }
            self.PigEyeRestLocalPos = nil

            if self.PigEyesBodygroup and self.PigEyesBodygroup >= 0 then
                self.PigVisual:SetBodygroup( self.PigEyesBodygroup, 0 )
            end

            self.PigEyesClosed = false
            self.NextPigBlink = CurTime() + math.Rand( 1.2, 3.8 )
            self.PigBlinkPattern = nil
            self.PigBlinkStep = 1
        end
    end

    function ENT:OnActivateMisc()
        BaseClass.OnActivateMisc( self )
        self.LightSprites = {}
        self:CreatePigVisual()
    end

    function ENT:OnRemove( fullUpdate )
        if IsValid( self.PigVisual ) then
            self.PigVisual:Remove()
            self.PigVisual = nil
        end

        BaseClass.OnRemove( self, fullUpdate )
    end

    function ENT:Draw()
        local mdl = self.PigVisual

        if not IsValid( mdl ) then
            self:CreatePigVisual()
            mdl = self.PigVisual
        end

        if not IsValid( mdl ) then return end

        local visualAng = self:GetAngles()
        local damageColor = GetPigDamageColor( self )

        mdl:SetPos( self:GetPos() + self:GetUp() * -10 )
        mdl:SetAngles( visualAng )
        mdl:SetColor( color_white )
        mdl:SetRenderMode( RENDERMODE_NORMAL )

        local now = CurTime()
        local headlightState = self.GetHeadlightState and self:GetHeadlightState() or 0
        local eyes = self.PigEyesBodygroup
        self.LightSprites = {}

        local chassisHealth = self.GetChassisHealth and self:GetChassisHealth() or self.MaxChassisHealth

        if self.LastPigChassisHealth and chassisHealth < self.LastPigChassisHealth - 0.1 then
            self.PigHurtBlinkUntil = math.max( self.PigHurtBlinkUntil or 0, now + 0.35 )
        end

        self.LastPigChassisHealth = chassisHealth

        if eyes and eyes >= 0 then
            local isHonking = self.GetIsHonking and self:GetIsHonking()
            local forceClosedEyes = now < ( self.PigHurtBlinkUntil or 0 )

            if self.GetEngineState and self:GetEngineState() == 1 and self.GetEngineHealth and self:GetEngineHealth() <= 0 then
                forceClosedEyes = true
            end

            if isHonking then
                mdl:SetBodygroup( eyes, 1 )
                self.PigEyesClosed = true
                self.PigBlinkPattern = nil
                self.PigBlinkStep = 1

                if not self.WasPigHonking then
                    local hornSounds = self.PigHornSounds
                    self:EmitSound( hornSounds[math.random( #hornSounds )], 120, math.random( 95, 110 ), 1 )
                end

                self.WasPigHonking = true

            elseif forceClosedEyes then
                mdl:SetBodygroup( eyes, 1 )
                self.PigEyesClosed = true
                self.PigBlinkPattern = nil
                self.PigBlinkStep = 1
                self.WasPigForceClosingEyes = true

            elseif self.WasPigHonking or self.WasPigForceClosingEyes then
                mdl:SetBodygroup( eyes, 0 )
                self.PigEyesClosed = false
                self.WasPigHonking = false
                self.WasPigForceClosingEyes = false
                self.PigBlinkPattern = nil
                self.PigBlinkStep = 1
                self.NextPigBlink = now + math.Rand( 1.0, 2.5 )

            elseif self.PigBlinkPattern then
                local step = self.PigBlinkPattern[self.PigBlinkStep]

                if step and now >= step[1] then
                    mdl:SetBodygroup( eyes, step[2] )
                    self.PigEyesClosed = step[2] == 1
                    self.PigBlinkStep = self.PigBlinkStep + 1

                    if self.PigBlinkStep > #self.PigBlinkPattern then
                        self.PigBlinkPattern = nil
                        self.PigBlinkStep = 1
                        self.NextPigBlink = now + math.Rand( 1.8, 5.5 )
                    end
                end

            elseif now >= ( self.NextPigBlink or 0 ) then
                local pattern = math.random( 1, 4 )

                if pattern == 1 then
                    -- Normal blink.
                    self.PigBlinkPattern = {
                        { now, 1 },
                        { now + math.Rand( 0.09, 0.14 ), 0 }
                    }

                elseif pattern == 2 then
                    -- Quick double blink.
                    local secondClose = now + math.Rand( 0.16, 0.23 )
                    self.PigBlinkPattern = {
                        { now, 1 },
                        { now + 0.08, 0 },
                        { secondClose, 1 },
                        { secondClose + math.Rand( 0.08, 0.12 ), 0 }
                    }

                elseif pattern == 3 then
                    -- Slightly longer sleepy blink.
                    self.PigBlinkPattern = {
                        { now, 1 },
                        { now + math.Rand( 0.18, 0.28 ), 0 }
                    }

                else
                    -- Short-spaced blink pair.
                    local secondClose = now + math.Rand( 0.38, 0.55 )
                    self.PigBlinkPattern = {
                        { now, 1 },
                        { now + 0.10, 0 },
                        { secondClose, 1 },
                        { secondClose + math.Rand( 0.09, 0.13 ), 0 }
                    }
                end

                self.PigBlinkStep = 1
            end
        end

        local speed = self:GetVelocity():Length2D()
        local seq = speed > 35 and self.PigWalkSeq or self.PigIdleSeq

        if speed > 55 and now >= ( self.NextPigStepSound or 0 ) then
            local stepSounds = self.PigStepSounds
            self:EmitSound( stepSounds[math.random( #stepSounds )], 72, math.random( 95, 110 ), 0.8 )
            self.NextPigStepSound = now + math.Clamp( 90 / speed, 0.16, 0.42 )
        end

        if seq and seq >= 0 and mdl:GetSequence() ~= seq then
            mdl:ResetSequence( seq )
        end

        mdl:SetPlaybackRate( speed > 35 and math.Clamp( speed / 140, 0.7, 1.8 ) or 1 )
        mdl:FrameAdvance( FrameTime() )
        render.SetColorModulation( damageColor.r / 255, damageColor.g / 255, damageColor.b / 255 )
        mdl:DrawModel()
        render.SetColorModulation( 1, 1, 1 )

        if headlightState > 0 and self.activeHeadlights then
            local brightness = self.PigEyesClosed and 0 or ( headlightState > 1 and 8 or 5 )

            for _, light in pairs( self.activeHeadlights ) do
                if IsValid( light ) then
                    light:SetBrightness( brightness )
                    light:Update()
                end
            end
        end

        if headlightState > 0 and not self.PigEyesClosed then
            mdl:SetupBones()

            local glowSize = headlightState > 1 and 30 or 22
            local flareSize = headlightState > 1 and 48 or 36

            self.PigEyeRestLocalPos = self.PigEyeRestLocalPos or {}
            self.PigAnimatedEyeWorldPos = self.PigAnimatedEyeWorldPos or {}

            for i, baseOffset in ipairs( self.PigEyeLightOffsets ) do
                local pos
                local bone = self.PigEyeBones and self.PigEyeBones[i]

                if bone then
                    local matrix = mdl:GetBoneMatrix( bone )
                    pos = matrix and matrix:GetTranslation()

                    if not pos then
                        pos = mdl:GetBonePosition( bone )
                    end
                end

                local localPos = pos and mdl:WorldToLocal( pos )

                if localPos and not self.PigEyeRestLocalPos[i] then
                    self.PigEyeRestLocalPos[i] = localPos
                end

                local animDelta = localPos and self.PigEyeRestLocalPos[i] and ( localPos - self.PigEyeRestLocalPos[i] ) or vector_origin

                pos = mdl:LocalToWorld( baseOffset + animDelta )
                self.PigAnimatedEyeWorldPos[i] = pos

                render.SetMaterial( eyeGlowMaterial )
                render.DrawSprite( pos, flareSize, flareSize, eyeFlareColor )
                render.DrawSprite( pos, glowSize, glowSize, eyeGlowColor )
            end
        end
    end
end

if SERVER then
    ENT.ChassisMass = 320
    ENT.SpawnPositionOffset = Vector( 0, 0, 35 )

    ENT.CollisionParticleSize = 0.5
    ENT.AngularDrag = Vector( -3.5, -2.0, -5.5 )

    ENT.StartupTime = 0.25
    ENT.BurnoutForce = 15
    ENT.UnflipForce = 14

    ENT.AirControlForce = Vector( 1.0, 1.5, 0.4 )
    ENT.AirMaxAngularVelocity = Vector( 350, 350, 180 )

    function ENT:InitializePhysics()
        self:SetSolid( SOLID_VPHYSICS )
        self:SetMoveType( MOVETYPE_VPHYSICS )
        self:PhysicsInitBox( Vector( -36, -24, 0 ), Vector( 36, 24, 26 ) )
        self:SetCollisionBounds( Vector( -36, -24, 0 ), Vector( 36, 24, 26 ) )
    end

    function ENT:GetGears()
        return {
            [-1] = 2.2,
            [0] = 0,
            [1] = 2.5,
            [2] = 1.35,
            [3] = 1.0,
            [4] = 0.78
        }
    end

    function ENT:CreateFeatures()
        self:SetColor( color_white )
        self:SetRenderMode( RENDERMODE_NORMAL )

        self:SetSteerConeMaxAngle( 0.25 )
        self:SetSteerConeMaxSpeed( 650 )
        self:SetMaxSteerAngle( 28 )
        self:SetCounterSteer( 0.25 )

        self:SetPowerDistribution( -0.55 )
        self:SetDifferentialRatio( 0.48 )
        self:SetBrakePower( 1200 )

        self:SetMinRPM( 650 )
        self:SetMaxRPM( 4800 )
        self:SetMinRPMTorque( 1600 )
        self:SetMaxRPMTorque( 2300 )
        self:SetTransmissionEfficiency( 0.72 )

        self:SetSuspensionLength( 7 )
        self:SetSpringStrength( 260 )
        self:SetSpringDamper( 1400 )

        self:SetForwardTractionMax( 1800 )
        self:SetSideTractionMultiplier( 10 )
        self:SetSideTractionMaxAng( 28 )
        self:SetSideTractionMax( 1600 )
        self:SetSideTractionMin( 450 )

        self:CreateSeat( Vector( 1, 0, 28 ), Angle( 0, 270, 0 ), Vector( 0, 70, 18 ), true )

        self:CreateWheel( Vector( 27, 21, 1 ), { steerMultiplier = 1 } )
        self:CreateWheel( Vector( 27, -21, 1 ), { steerMultiplier = 1 } )
        self:CreateWheel( Vector( -27, 21, 1 ) )
        self:CreateWheel( Vector( -27, -21, 1 ) )

        for _, wheel in ipairs( self.wheels ) do
            Glide.HideEntity( wheel, true )
        end

        self:ChangeWheelRadius( 8 )

        timer.Simple( 0.15, function()
            if not IsValid( self ) then return end

            local spawnSounds = {
                "psnm/pig/say1.wav",
                "psnm/pig/say2.wav",
                "psnm/pig/say3.wav"
            }

            self:EmitSound( spawnSounds[math.random( #spawnSounds )], 120, math.random( 95, 110 ), 1 )
        end )
    end
end
