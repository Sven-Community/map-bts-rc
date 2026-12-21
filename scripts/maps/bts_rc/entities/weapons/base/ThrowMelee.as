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

const bool Reg_env_throwable_melee = CustomEntity( "env_throwable_melee", false ); // disable-line W117

final class env_throwable_melee : ScriptBaseAnimating
{
	ThrowMelee@ data;
	private bool m_CanPickup = false;
	private string m_WeaponClassname;

	void Spawn()
	{
		// Data is assigned after Create(), so only set safe defaults here.
		self.pev.solid = SOLID_NOT;
		self.pev.effects |= EF_NODRAW;
	}

	void DoThrow()
	{
		CBasePlayer@ player = this.data.Player.toPlayer;
		CBasePlayerWeapon@ weapon = this.data.Weapon.toPlayerWeapon;

		player.SetAnimation( PLAYER_ANIM::PLAYER_ATTACK1 );

		this.m_WeaponClassname = weapon.GetClassname();
		g_EntityFuncs.SetModel( self, string( this.data.Model ) );
		g_EntityFuncs.SetSize( self.pev, this.data.Mins, this.data.Maxs );

		Math.MakeVectors( player.pev.v_angle + player.pev.punchangle );
		const Vector origin = player.GetGunPosition()
			+ g_Engine.v_forward * this.data.Offset.x
			+ g_Engine.v_up * this.data.Offset.y
			+ g_Engine.v_right * this.data.Offset.z;

		g_EntityFuncs.SetOrigin( self, origin );
		self.pev.angles = this.data.AnglesOffset;
		// Orient with the thrower so the spin axis matches rotation
		self.pev.angles[0] += player.pev.v_angle.x;
		self.pev.angles[1] += player.pev.v_angle.y;
		self.pev.velocity = g_Engine.v_forward * this.data.Speed + player.pev.velocity;
		Math.MakeVectors( Vector( 0, player.pev.v_angle.y, 0 ) );
		self.pev.avelocity = g_Engine.v_right * this.data.AngularVelocity.x;
		self.pev.movetype = MOVETYPE::MOVETYPE_BOUNCE;
		self.pev.solid = this.data.Solid;
		// I though the engine was in charge of this but seems not. Reimplemented a weird one at the think function.
// 		self.pev.gravity = this.data.Gravity;
		self.pev.dmg = this.data.Damage;
		self.pev.effects &= ~EF_NODRAW;
		self.pev.flags &= ~FL_ONGROUND;

		player.RemovePlayerItem( weapon );
//		player.pev.weapons &= ~( 1 << weapon.m_iId );
		g_EntityFuncs.Remove( weapon );
		@weapon = null;

		g_PlayerFuncs.GetNextBestWeapon( player, null );

		SetTouch( TouchFunction( this.ThrownTouch ) );

		SetThink( ThinkFunction( this.ThrownThink ) );
		self.pev.nextthink = g_Engine.time;
	}

	void ThrownThink()
	{
		self.pev.nextthink = g_Engine.time + 0.1f;

		if( !this.m_CanPickup )
		{
			self.pev.velocity.z *= this.data.Gravity;

			if( self.pev.velocity.Length() <= 64 )
			{
				self.pev.velocity = self.pev.avelocity = g_vecZero;
				self.pev.movetype = MOVETYPE_TOSS;
				self.pev.solid = SOLID_TRIGGER;
				this.m_CanPickup = true;
				g_EntityFuncs.SetSize( self.pev, Vector( -16, -16, 0 ), Vector( 16, 16, 16 ) );
				g_EntityFuncs.SetOrigin( self, self.pev.origin );
			}

			self.pev.dmgtime = g_Engine.time + 120.0f; // 2 minutes alive or so.
			return;
		}

		// Already on floor?
		if( self.pev.solid == SOLID_TRIGGER && ( self.pev.flags & FL_ONGROUND ) != 0  )
		{
			// Add to 360 if greater than 180 otherwise sub to 0
			self.pev.angles[0] = Math.clamp( 0, 360, self.pev.angles[0] * ( self.pev.angles[0] > 180 ? 1.5f : 0.5f ) );
			self.pev.angles[2] = Math.clamp( 0, 360, self.pev.angles[2] * ( self.pev.angles[2] > 180 ? 1.5f : 0.5f ) );
		}

		// Dead yet?
		if( self.pev.dmgtime < g_Engine.time )
		{
			if( self.pev.rendermode != RenderModes::kRenderTransTexture )
			{
				self.pev.renderamt = 255;
				self.pev.rendermode = RenderModes::kRenderTransTexture;
			}
			else if( self.pev.renderamt > 0 )
			{
				self.pev.renderamt = Math.max( 0, self.pev.renderamt );
			}
			else
			{
				g_EntityFuncs.Remove( self );
			}
		}
	}

	void ThrownTouch( CBaseEntity@ other )
	{
		if( this.data.Touch !is null && other !is null && other.edict() !is self.pev.owner && !this.data.Touch( other, this ) )
			return;

		if( other is null )
			return;

		if( this.m_CanPickup )
		{
			CBasePlayer@ player;

			if( other.IsPlayer()
			&& ( @player = cast<CBasePlayer@>( other ) ) !is null
			&& player.IsConnected()
			&& player.IsAlive()
			&& player.HasNamedPlayerItem( this.m_WeaponClassname ) is null )
			{
				Player::GiveItem( player, this.m_WeaponClassname, null, true, true );
				g_EntityFuncs.Remove( self );
			}
			return;
		}

        if( ( self.pev.flags & FL_ONGROUND ) != 0 )
        {
            self.pev.velocity = self.pev.velocity * 0.5f;
            self.pev.avelocity = self.pev.avelocity * 0.4f;
        }
        else
        {
            self.pev.velocity = self.pev.velocity * 0.75f;
            self.pev.avelocity = self.pev.avelocity * 0.65f;
        }

		if( self.pev.velocity.Length() <= 64 )
			return;

		CBasePlayer@ player = this.data.Player.toPlayer;

		TraceResult tr = g_Utility.GetGlobalTrace();
		Vector direction = self.pev.velocity;

		if( direction.Length() <= 1.0f )
		{
			Math.MakeVectors( self.pev.angles );
			direction = g_Engine.v_forward;
		}
		else
		{
			direction = direction.Normalize();
		}

		if( other.pev.takedamage != DAMAGE_NO )
		{
			entvars_t@ attacker = ( player !is null ? player.pev : self.pev );
			g_WeaponFuncs.ClearMultiDamage();
			other.TraceAttack( attacker, this.data.Damage, direction, tr, this.data.DamageType );
			g_WeaponFuncs.ApplyMultiDamage( self.pev, attacker );
		}

		weapons::TraceEffects( tr );

		if( !this.data.HitFleshSound.IsEmpty() && other.pev.takedamage > DAMAGE_NO && ( other.IsMonster() || other.IsPlayer() ) && other.Classify() != CLASS_MACHINE )
		{
			g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_ITEM, this.data.HitFleshSound, 1.0f, ATTN_NORM, 0, PITCH_NORM );
		}
		else if( !this.data.HitSound.IsEmpty() )
		{
			g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_ITEM, this.data.HitSound, 1.0f, ATTN_NORM, 0, PITCH_NORM );
		}

		if( this.data.Decal != -1 && other.pev.solid == SOLID_BSP )
		{
			g_Utility.DecalTrace( tr, this.data.Decal );
		}
	}
}

funcdef bool ThrowMeleeTouchCallback( CBaseEntity@ other, env_throwable_melee@ throwable );

final class ThrowMelee
{
	string Model;
	Vector Mins = Vector( -2, -2, -2 );
	Vector Maxs = Vector( 2, 2, 2 );
	Vector Offset = Vector( 10, 6, 20 ); // forward, up, right
	Vector AnglesOffset = Vector( 90, 0, -90 ); // pitch, yaw, roll
	Vector AngularVelocity = Vector( -800, 0, 0 );
	float Speed = 1200.0f;
	float Delay = 0.0f;
	float Cooldown = 1.0f;
	float Damage = 0.0f;
	float Gravity = 0.5f;
	int Solid = SOLID_BBOX;
	int DamageType = DMG_CLUB | DMG_BTS_WEAPON;
	int Decal = -1;
	string HitSound;
	string HitFleshSound;
	Handle::Player Player;
	Handle::PlayerWeapon Weapon;
	Handle::ScriptEntity@ Thrown;
	ThrowMeleeTouchCallback@ Touch;

	ThrowMelee() { }

	ThrowMelee@ SetModel( const string&in model )
	{
		this.Model = model;
		return this;
	}

	ThrowMelee@ SetTouch( ThrowMeleeTouchCallback@ touch )
	{
		@this.Touch = touch;
		return this;
	}

	ThrowMelee@ SetSize( const Vector&in mins, const Vector&in maxs )
	{
		this.Mins = mins;
		this.Maxs = maxs;
		return this;
	}

	ThrowMelee@ SetOffset( const Vector&in offset )
	{
		this.Offset = offset;
		return this;
	}

	ThrowMelee@ SetOffset( float forward, float up, float right )
	{
		this.Offset = Vector( forward, up, right );
		return this;
	}

	ThrowMelee@ SetAnglesOffset( const Vector&in angles )
	{
		this.AnglesOffset = angles;
		return this;
	}

	ThrowMelee@ SetAngularVelocity( const Vector&in velocity )
	{
		this.AngularVelocity = velocity;
		return this;
	}

	ThrowMelee@ SetSpeed( float speed )
	{
		this.Speed = speed;
		return this;
	}

	ThrowMelee@ SetDelay( float delay )
	{
		this.Delay = Math.max( 0.0f, delay );
		return this;
	}

	ThrowMelee@ SetCooldown( float cooldown )
	{
		this.Cooldown = Math.max( 0.0f, cooldown );
		return this;
	}

	ThrowMelee@ SetDamage( float damage )
	{
		this.Damage = damage;
		return this;
	}

	ThrowMelee@ SetGravity( float gravity )
	{
		this.Gravity = Math.clamp( 0.001f, 1.0f, gravity );
		return this;
	}

	ThrowMelee@ SetSolid( int solid )
	{
		this.Solid = solid;
		return this;
	}

	ThrowMelee@ SetDamageType( int damageType )
	{
		this.DamageType = damageType;
		return this;
	}

	ThrowMelee@ SetDecal( int decal )
	{
		this.Decal = decal;
		return this;
	}

	ThrowMelee@ SetHitSound( const string&in sound )
	{
		this.HitSound = sound;
		return this;
	}

	ThrowMelee@ SetHitFleshSound( const string&in sound )
	{
		this.HitFleshSound = sound;
		return this;
	}

	ThrowMelee@ SetPlayer( Handle::Player&in player )
	{
		this.Player.SetEntity( player.toEntity );
		return this;
	}

	ThrowMelee@ SetPlayer( CBasePlayer@ player )
	{
		this.Player.SetEntity( player );
		return this;
	}

	ThrowMelee@ SetWeapon( Handle::PlayerWeapon&in weapon )
	{
		this.Weapon.SetEntity( weapon.toEntity );
		return this;
	}

	ThrowMelee@ SetWeapon( CBasePlayerWeapon@ weapon )
	{
		this.Weapon.SetEntity( weapon );
		return this;
	}

	// Finish config. Throw now, or schedule the throw after Delay.
	Handle::ScriptEntity@ Throw()
	{
		CBasePlayer@ player = this.Player.toPlayer;
		CBasePlayerWeapon@ weapon = this.Weapon.toPlayerWeapon;

		dictionary@ data = weapon.GetUserData();

		if( data.get( "thrown_weapon", @this.Thrown ) && this.Thrown.Valid )
			return this.Thrown;

		Math.MakeVectors( player.pev.v_angle + player.pev.punchangle );

		const Vector origin = player.GetGunPosition()
			+ g_Engine.v_forward * this.Offset.x
			+ g_Engine.v_up * this.Offset.y
			+ g_Engine.v_right * this.Offset.z;

		TraceResult tr;
		g_Utility.TraceHull( origin, origin, dont_ignore_monsters, head_hull, player.edict(), tr );

		if( tr.fStartSolid != 0 || tr.fAllSolid != 0 || tr.fInOpen == 0 )
			return null;

		@this.Thrown = Handle::ScriptEntity( g_EntityFuncs.Create( "env_throwable_melee", g_vecZero, g_vecZero, true, player.edict() ) );

		@data[ "thrown_weapon" ] = this.Thrown;

		env_throwable_melee@ thrownClass = cast<env_throwable_melee@>( this.Thrown.toCustomEntity );

		@thrownClass.data = this;

		if( this.Delay <= 0.0f )
		{
			thrownClass.DoThrow();
		}
		else
		{
			// Lock attacks during attack anim. the actual throw happens in DoThrow().
			weapons::SetCooldown( weapon, player, this.Delay );
			g_Scheduler.SetTimeout( @thrownClass, "DoThrow", this.Delay );
		}

		return this.Thrown;
	}
}
