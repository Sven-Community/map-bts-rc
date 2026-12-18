/**
*   Copyright (c) 2026 Mikk155 and contributors of bts_rc
*
*   Permission is hereby granted, free of charge, to any person obtaining a copy
*   of this software to use, copy, modify, merge, publish, distribute, sublicense,
*   and/or sell copies of the Software under the following conditions:
*
*   A reference to the original project must be included in all copies or substantial
*   portions of the Software. This must include, at minimum, a URL to:
*   https://github.com/Sven-Community/map-bts-rc
*
*   The above copyright notice and this permission notice shall be included in all
*   copies of the Software when distributed as a whole.
*
*   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED.
**/

/*
    Author: Nero
    Refactored, Optimized and exported config by Mikk155 13/12/2026
*/

final class ASSnapbug : IConfigurable
{
    const string& GetName() const override
    {
        return "monster_snapbug";
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Monster snapbug",
            "description": "Controls snapbug settings.",
            "allOf":
            [
                "IConfigurable"
            ],
            "properties":
            {
                "health":
                {
                    "type": "number",
                    "minimum": 1,
                    "description": "Monster health."
                },
                "damage_bite":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Damage dealt by the initial leap bite."
                },
                "damage_attached":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Damage dealt every interval while attached to a player."
                },
                "damage_time":
                {
                    "type": "array",
                    "items":
                    {
                        "type": "number",
                        "minimum": 0.1
                    },
                    "minItems": 2,
                    "maxItems": 2,
                    "description": "Seconds between damage while attached to a player (random min/max)."
                },
                "hud_color":
                {
                    "type": "array",
                    "items":
                    {
                        "type": "number",
                        "minimum": 0,
                        "maximum": 255
                    },
                    "minItems": 4,
                    "maxItems": 4,
                    "description": "Fade screen HUD colour."
                },
                "arrs_immune":
                {
                    "type": "array",
                    "items":
                    {
                        "type": "string"
                    },
                    "description": "Player models that snapbugs cannot attach to."
                },
                "hud_icon":
                {
                    "type": "array",
                    "items":
                    {
                        "type": "number",
                        "minimum": 0.0,
                        "maximum": 1.0
                    },
                    "minItems": 2,
                    "maxItems": 2,
                    "description": "Horizontal and Vertical position of the attached snapbug sprite."
                }
            }
        }""";
    }

    uint8[] hud_color(4);
    float health;
    float damage_bite;
    float damage_attached;
    float[] damage_time(2);
    float[] hud_icon(2);

    array<string> arrs_immune;

    array<ScriptSchedule@> m_Schedules =
    {
        ScriptSchedule( ( bits_COND_ENEMY_OCCLUDED | bits_COND_NO_AMMO_LOADED ), 0, "SBRangeAttack1" ),
        ScriptSchedule( ( bits_COND_ENEMY_OCCLUDED | bits_COND_NO_AMMO_LOADED ), 0, "SBRAFast" )
    };

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.health = float( config[ "health" ] );
        this.damage_bite = float( config[ "damage_bite" ] );
        this.damage_attached = float( config[ "damage_attached" ] );
        meta_api::json::v2::json@ damageTimes = config[ "damage_time" ];
        this.damage_time[0] = float( damageTimes[0] );
        this.damage_time[1] = float( damageTimes[1] );
        meta_api::json::v2::json@ hudColor = config[ "hud_color" ];
        this.hud_color[0] = int( hudColor[0] );
        this.hud_color[1] = int( hudColor[1] );
        this.hud_color[2] = int( hudColor[2] );
        this.hud_color[3] = int( hudColor[3] );
        meta_api::json::v2::json@ hudPos = config[ "hud_icon" ];
        this.hud_icon[0] = float( hudPos[0] );
        this.hud_icon[1] = float( hudPos[1] );

        meta_api::json::v2::json@ jImmune = config[ "arrs_immune" ];

        if( jImmune !is null )
        {
            this.arrs_immune.resize( 0 );
            uint length = jImmune.Length();

            for( uint ui = 0; ui < length; ui++ )
            {
                this.arrs_immune.insertLast( string( jImmune[ ui ] ) );
            }
        }

        if( g_MapConfig.MapLoading )
        {
            ScriptSchedule@ RangeAttack1 = this.m_Schedules[ 0 ];
            RangeAttack1.AddTask( ScriptTask( TASK_STOP_MOVING ) );
            RangeAttack1.AddTask( ScriptTask( TASK_FACE_IDEAL ) );
            RangeAttack1.AddTask( ScriptTask( TASK_RANGE_ATTACK1 ) );
            RangeAttack1.AddTask( ScriptTask( TASK_SET_ACTIVITY, float( ACT_IDLE ) ) );
            RangeAttack1.AddTask( ScriptTask( TASK_FACE_IDEAL ) );
            RangeAttack1.AddTask( ScriptTask( TASK_WAIT_RANDOM, 0.5 ) );

            ScriptSchedule@ RangeAttack1Fast = this.m_Schedules[ 1 ];
            RangeAttack1Fast.AddTask( ScriptTask( TASK_STOP_MOVING ) );
            RangeAttack1Fast.AddTask( ScriptTask( TASK_FACE_IDEAL ) );
            RangeAttack1Fast.AddTask( ScriptTask( TASK_RANGE_ATTACK1 ) );
            RangeAttack1Fast.AddTask( ScriptTask( TASK_SET_ACTIVITY, float( ACT_IDLE ) ) );

            g_Game.PrecacheModel( "models/bts_rc/monsters/snapbug.mdl" );
            g_Game.PrecacheModel( "models/bts_rc/monsters/snapbugattach.mdl" );
            g_Game.PrecacheModel( "sprites/bts_rc/bts_rc_snapbug.spr" );

            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_idle1.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_idle2.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_alert3.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_pain1.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_pain2.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_attack1.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_attack2.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_die1.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_die2.wav" );

            g_CustomEntityFuncs.RegisterCustomEntity( "monster_snapbug", "monster_snapbug" );
        }

        return true;
    }
}

ASSnapbug gpSnapbug;

// From Half-Life headcrab.cpp
class monster_snapbug : ScriptBaseMonsterEntity
{
    // Reset snapbug state as detached monster.
    void Detach( bool bReinit = true )
    {
        CBaseEntity@ owner;
        CBasePlayer@ player;

        if( self.pev.movetype == MOVETYPE::MOVETYPE_FOLLOW || self.pev.owner !is null || self.pev.aiment !is null )
        {
            if( self.pev.owner !is null
            && ( @owner = g_EntityFuncs.Instance( self.pev.owner ) ) !is null
            && ( @player = cast<CBasePlayer@>( owner ) ) !is null )
            {
                // Trace to avoid relocating inside a wall.
                Math.MakeVectors( player.pev.angles );
                Vector vecStart = player.Center() + Vector( 0, 0, 16 );
                Vector vecEnd = vecStart + g_Engine.v_forward * -96.0;
                TraceResult tr;
                g_Utility.TraceHull( vecStart, vecEnd, dont_ignore_monsters, head_hull, owner.edict(), tr );

                Vector vecOrigin = vecEnd;

                if( tr.fAllSolid != 0 || tr.fStartSolid != 0 )
                {
                    vecOrigin = vecStart;
                }
                else if( tr.flFraction < 1.0f )
                {
                    vecOrigin = tr.vecEndPos + tr.vecPlaneNormal * 8.0;
                }

                g_EntityFuncs.SetOrigin( self, vecOrigin );

                player.GetUserData().delete( "snapbugged" );
                g_PlayerFuncs.HudToggleElement( player, 2, false );
            }

            @self.pev.owner = null;
            @self.pev.aiment = null;
            self.pev.movetype = MOVETYPE::MOVETYPE_STEP;
        }

        SetTouch( null );
        SetThink( null );

        this.ReassignModel( "models/bts_rc/monsters/snapbug.mdl" );

        self.pev.scale = 1.0;
        self.pev.flags &= ~FL_ONGROUND;

        if( bReinit && self.IsAlive() )
        {
            self.m_MonsterState = MONSTERSTATE_NONE;
            self.pev.nextthink = 0.0f;
            self.MonsterInit();
        }
    }

    // Reset animation before swapping models to avoid carrying an out-of-range sequence index that causes a crash in the client.
    private void ReassignModel( const string& in szModel )
    {
        self.pev.sequence = 0;
        self.pev.gaitsequence = 0;
        self.pev.frame = 0;
        self.ResetSequenceInfo();
        g_EntityFuncs.SetModel( self, szModel );
        self.pev.sequence = 0;
        self.pev.gaitsequence = 0;
        self.pev.frame = 0;
        self.ResetSequenceInfo();
    }

    void Spawn()
    {
        this.Detach();

        g_EntityFuncs.SetSize( self.pev, Vector( -12, -12, 0 ), Vector( 12, 12, 24 ) );

        if( self.pev.health <= 0 )
            self.pev.health = gpSnapbug.health;

        self.pev.solid = SOLID_SLIDEBOX;
        self.m_bloodColor = BLOOD_COLOR_GREEN;
        self.pev.view_ofs = Vector( 0, 0, 20 );
        self.pev.yaw_speed = 5;
        self.m_flFieldOfView = 0.5;
        self.m_FormattedName = "Snapbug";

        @this.m_Schedules = @gpSnapbug.m_Schedules;

        self.MonsterInit();
    }

    void SetYawSpeed() // disable-line W119
    {
        self.pev.yaw_speed = 240;
    }

    void RunTask( Task@ pTask )
    {
        if( ( pTask.iTask == TASK_RANGE_ATTACK1 || pTask.iTask == TASK_RANGE_ATTACK2 ) && self.m_fSequenceFinished )
        {
            self.TaskComplete();
            SetTouch( null );
            self.m_IdealActivity = ACT_IDLE;
            return;
        }

        BaseClass.RunTask( pTask );
    }

    void StartTask( Task@ pTask )
    {
        self.m_iTaskStatus = 1; // TASKSTATUS_RUNNING

        switch( pTask.iTask )
        {
            case TASK_RANGE_ATTACK1:
            {
                g_SoundSystem.EmitSound( self.edict(), CHAN_WEAPON, "bts_rc/snapbug/sb_attack1.wav", VOL_NORM, ATTN_IDLE );
                self.m_IdealActivity = ACT_RANGE_ATTACK1;
                SetTouch( TouchFunction( this.LeapTouch ) );
                break;
            }

            default:
                BaseClass.StartTask( pTask );
                break;
        }
    }

    int Classify()
    {
        return CLASS_ALIEN_PREY;
    }

    void PainSound()
    {
        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, ( RandomUint( 1, self ) == 1 ? "bts_rc/snapbug/sb_pain2.wav" : "bts_rc/snapbug/sb_pain1.wav" ), VOL_NORM, ATTN_IDLE );
    }

    void DeathSound() // disable-line W119
    {
        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, ( RandomUint( 1, self ) == 1 ? "bts_rc/snapbug/sb_die1.wav" : "bts_rc/snapbug/sb_die2.wav" ), VOL_NORM, ATTN_IDLE );
    }

    void IdleSound()
    {
        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, ( RandomUint( 1, self ) == 1 ? "bts_rc/snapbug/sb_idle2.wav" : "bts_rc/snapbug/sb_idle1.wav" ), VOL_NORM, ATTN_IDLE );
    }

    void AlertSound() // disable-line W119
    {
        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, "bts_rc/snapbug/sb_alert3.wav", VOL_NORM, ATTN_IDLE );
    }

    void HandleAnimEvent( MonsterEvent@ pEvent )
    {
        if( pEvent.event == 2 )
        {
            self.pev.flags &= ~FL_ONGROUND;

            g_EntityFuncs.SetOrigin( self, self.pev.origin + Vector( 0, 0, 1 ) ); // take him off ground so engine doesn't instantly reset onground
            Math.MakeVectors( self.pev.angles );

            Vector vecJumpDir;
            CBaseEntity@ enemy = self.m_hEnemy.GetEntity();

            if( enemy !is null )
            {
                float gravity = g_MapConfig.Gravity;

                if( gravity <= 1 )
                {
                    gravity = 1;
                }

                // How fast does the snapbug need to travel to reach that height given gravity?
                float height = enemy.pev.origin.z + enemy.pev.view_ofs.z - self.pev.origin.z;

                if( height < 16 )
                {
                    height = 16;
                }

                float speed = sqrt( 2 * gravity * height );
                float time = speed / gravity;

                // Scale the sideways velocity to get there at the right time
                vecJumpDir = ( enemy.pev.origin + enemy.pev.view_ofs - self.pev.origin ) * ( 1.0 / time );

                // Speed to offset gravity at the desired height
                vecJumpDir.z = speed;

                // Don't jump too far/fast
                float distance = vecJumpDir.Length();

                if( distance > 650 )
                {
                    vecJumpDir = vecJumpDir * ( 650.0 / distance );
                }
            }
            else
            {
                // jump hop, don't care where
                vecJumpDir = Vector( g_Engine.v_forward.x, g_Engine.v_forward.y, g_Engine.v_up.z ) * 350;
            }

            int sound = RandomUint( 2, self );

            if( sound != 0 )
            {
                g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, ( sound == 1 ? "bts_rc/snapbug/sb_attack2.wav" : "bts_rc/snapbug/sb_attack1.wav" ), VOL_NORM, ATTN_IDLE );
            }

            self.pev.velocity = vecJumpDir;
            self.m_flNextAttack = g_Engine.time + 6.0;
        }
        else
        {
            BaseClass.HandleAnimEvent( pEvent );
        }
    }

    bool CheckRangeAttack1( float flDot, float flDist ) // disable-line W119
    {
        return self.pev.FlagBitSet( FL_ONGROUND ) && flDist <= 256.0 && flDot >= 0.65;
    }

    Schedule@ GetScheduleOfType( int iType )
    {
        if( iType == SCHED_RANGE_ATTACK1 )
        {
            return gpSnapbug.m_Schedules[ 1 ];
        }

        return BaseClass.GetScheduleOfType( iType );
    }

    void LeapTouch( CBaseEntity@ other )
    {
        if( self.pev.movetype == MOVETYPE::MOVETYPE_FOLLOW || self.pev.owner !is null || self.pev.aiment !is null )
        {
            SetTouch( null );
            return;
        }

        if( other is null
        || other.pev.takedamage == DAMAGE::DAMAGE_NO
        || !other.IsMonster()
        || self.IRelationship( other ) == R_AL )
        {
            return;
        }

        SetTouch( null );

        g_SoundSystem.EmitSound( self.edict(), CHAN_WEAPON, "headcrab/hc_headbite.wav", VOL_NORM, ATTN_IDLE );

        other.TakeDamage( self.pev, self.pev, gpSnapbug.damage_bite, DMG_SLASH );

        CBasePlayer@ player;

        if( !other.IsPlayer() || !other.IsAlive() || ( @player = cast<CBasePlayer@>( other ) ) is null )
        {
            return;
        }

        Player::ScreenFade::Create()
            .SetPlayer( player )
            .SetColor( gpSnapbug.hud_color[0], gpSnapbug.hud_color[1], gpSnapbug.hud_color[2], gpSnapbug.hud_color[3] )
            .SetDuration( 1.0f, 0.5f )
            .SetFlag( FFADE::FFADE_MODULATE )
            .SetFlag( FFADE::FFADE_IN )
        .Send();

        dictionary@ data = player.GetUserData();

        if( data.exists( "antidote" ) )
            return;

        Handle::ScriptEntity@ oldSnapbug;

        if( data.get( "snapbugged", @oldSnapbug ) )
        {
            if( oldSnapbug !is null && oldSnapbug.Valid )
                return;

            data.delete( "snapbugged" );
        }

        edict_t@ edict = player.edict();

        KeyValueBuffer@ kvb = g_EngineFuncs.GetInfoKeyBuffer( edict );
        string model = kvb.GetValue( "model" );

        if( gpSnapbug.arrs_immune.find( model ) >= 0 )
        {
            return;
        }

        Handle::ScriptEntity@ snapbugHandle = Handle::ScriptEntity( self );
        @data[ "snapbugged" ] = snapbugHandle;

        self.Stop();

        @self.pev.owner = edict;

        this.ReassignModel( "models/bts_rc/monsters/snapbugattach.mdl" );
        self.pev.scale = 0.3;
        m_flAttachTime = g_Engine.time;
        m_flDealDamage = g_Engine.time + Math.RandomFloat( gpSnapbug.damage_time[0], gpSnapbug.damage_time[1] );

        SetThink( ThinkFunction( this.AttachedThink ) );
        self.pev.nextthink = g_Engine.time;

        @self.pev.aiment = edict;
        self.pev.movetype = MOVETYPE::MOVETYPE_FOLLOW;

        HUDSpriteParams hudParamsSnapbug;
        hudParamsSnapbug.fadeinTime = 0.0;
        hudParamsSnapbug.fadeoutTime = 0.0;
        hudParamsSnapbug.holdTime = 99999;
        hudParamsSnapbug.effect = 0;
        hudParamsSnapbug.channel = 2;
        hudParamsSnapbug.spritename = "bts_rc/bts_rc_snapbug.spr";
        hudParamsSnapbug.x = gpSnapbug.hud_icon[0];
        hudParamsSnapbug.y = gpSnapbug.hud_icon[1];
        hudParamsSnapbug.color1 = RGBA_WHITE;
        hudParamsSnapbug.frame = 0;

        g_PlayerFuncs.HudCustomSprite( player, hudParamsSnapbug );
    }

    void Killed( entvars_t@ attacker, int gib )
    {
        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, ( RandomUint( 1, self ) == 1 ? "bts_rc/snapbug/sb_die1.wav" : "bts_rc/snapbug/sb_die2.wav" ), VOL_NORM, ATTN_IDLE );
        this.Detach( false );
        BaseClass.Killed( attacker, gib );
    }

    // Dis stupid ass game.
    // WARNING: Angelscript: CASBaseCallable::Execute: maximum recursion count '16' reached!
    // ERROR: Angelscript: CASBaseCallable::Call: Execution of function '::TraceAttack' failed!
    private bool m_locktrace;
    void TraceAttack( entvars_t@ attacker, float damage, const Vector&in dir, TraceResult&in tr, int bits )
    {
        if( this.m_locktrace )
            return;

        this.m_locktrace = true;
        BaseClass.TraceAttack( attacker, damage, dir, tr, bits );
        this.m_locktrace = false;

        const bool wasAttached = ( self.pev.movetype == MOVETYPE::MOVETYPE_FOLLOW || self.pev.owner !is null || self.pev.aiment !is null );

        if( wasAttached && attacker !is null && ( attacker.flags & FL_CLIENT ) != 0 )
        {
            this.Detach( false );
        }
    }

    int TakeDamage( entvars_t@ inflictor, entvars_t@ attacker, float damage, int bits )
    {
        const bool wasAttached = ( self.pev.movetype == MOVETYPE::MOVETYPE_FOLLOW || self.pev.owner !is null || self.pev.aiment !is null );

        if( wasAttached )
        {
            this.Detach( false );
        }

        int result = BaseClass.TakeDamage( inflictor, attacker, damage, bits );

        // If it survived being knocked off, reinitialize AI.
        if( wasAttached && self.IsAlive() )
        {
            self.MonsterInit();
        }

        return result;
    }

    private float m_flDealDamage;
    private float m_flAttachTime;

    void AttachedThink()
    {
        if( self.pev.movetype != MOVETYPE::MOVETYPE_FOLLOW || self.pev.aiment is null )
        {
            this.Detach();
            return;
        }

        CBaseEntity@ owner;
        CBasePlayer@ player;
        dictionary@ data;

        if( self.pev.owner is null
        || ( @owner = g_EntityFuncs.Instance( self.pev.owner ) ) is null
        || ( @player = cast<CBasePlayer@>( owner ) ) is null
        || !player.IsConnected()
        || !player.IsAlive()
        || ( @data = player.GetUserData() ) is null
        || data.exists( "antidote" ) )
        {
            this.Detach();
            return;
        }

        if( m_flDealDamage < g_Engine.time )
        {
            g_SoundSystem.EmitSoundDyn( owner.edict(), CHAN_WEAPON, "headcrab/hc_headbite.wav", VOL_NORM, ATTN_IDLE, 0, PITCH_HIGH );
            g_SoundSystem.EmitSound( owner.edict(), CHAN_VOICE, ( RandomUint( 1, self ) == 1 ? "bts_rc/snapbug/sb_idle2.wav" : "bts_rc/snapbug/sb_idle1.wav" ), VOL_NORM, ATTN_IDLE );

            owner.pev.punchangle.x = -2;

            TraceResult tr;
            Math.MakeVectors( owner.pev.angles );

            Vector vecTraceEnd = owner.Center() + Vector( 0, 0, 16 );
            Vector vecBehindPlayer = vecTraceEnd + g_Engine.v_forward * -128.0;
            g_Utility.TraceLine( vecBehindPlayer, vecBehindPlayer + g_Engine.v_forward * 120.0, dont_ignore_monsters, self.edict(), tr );

            g_WeaponFuncs.SpawnBlood( vecTraceEnd + g_Engine.v_forward * -8.0, BLOOD_COLOR_RED, gpSnapbug.damage_attached );
            owner.TraceBleed( gpSnapbug.damage_attached, ( tr.vecEndPos - vecBehindPlayer ).Normalize(), tr, DMG_POISON );

            NetworkMessage m1( MSG_ONE, NetworkMessages::Damage, owner.edict() );
                m1.WriteByte( int( gpSnapbug.damage_attached ) ); // pev->dmg_save
                m1.WriteByte( int( gpSnapbug.damage_attached ) ); // pev->dmg_take
                m1.WriteLong( DMG_POISON );   // visibleDamageBits
                m1.WriteCoord( vecBehindPlayer.x );
                m1.WriteCoord( vecBehindPlayer.y );
                m1.WriteCoord( vecBehindPlayer.z );
            m1.End();

            player.TakeDamage( self.pev, self.pev, gpSnapbug.damage_attached, DMG_GENERIC );

            Player::ScreenFade::Create()
                .SetPlayer( player )
                .SetColor( gpSnapbug.hud_color[0], gpSnapbug.hud_color[1], gpSnapbug.hud_color[2], gpSnapbug.hud_color[3] )
                .SetDuration( 1.0f, 0.5f )
                .SetFlag( FFADE::FFADE_MODULATE )
                .SetFlag( FFADE::FFADE_IN )
            .Send();

            if( !player.IsAlive() )
            {
                this.Detach();
                return;
            }

            m_flDealDamage = g_Engine.time + Math.RandomFloat( gpSnapbug.damage_time[0], gpSnapbug.damage_time[1] );
        }

        self.pev.nextthink = g_Engine.time + 0.1;
    }
}
