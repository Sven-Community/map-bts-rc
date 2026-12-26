/*
	Author: Mikk
	Help Support: SoloKiller
	Idea: AraseFiq
*/

final class ASVoice
{
	private
		string m_Type;

	private
		float m_Cooldown;

	const float get_Cooldown() const property
	{
		return this.m_Cooldown;
	}

	private
		float m_Volume;

	const float get_Volume() const property
	{
		return this.m_Volume;
	}

	private
		array<string>@ m_Voices;

	const array<string>@ get_Voices() const property
	{
		return this.m_Voices;
	}

	private
		string m_LastUsed;

	const string& get_LastUsed() const property
	{
		return this.m_LastUsed;
	}

	ASVoice( const string&in label, float cooldown, float volume, array<string>@ sounds )
	{
		this.m_Type = "voice." + label;
		this.m_Cooldown = cooldown;
		this.m_Volume = volume;
		@this.m_Voices = sounds;

		const uint length = sounds.length();

		for( uint ui = 0; ui < length; ui++ )
		{
			string sound = sounds[ui];
			g_SoundSystem.PrecacheSound( sound );
		}
	}

	// Play a random voice from the list. returns false if couldn't play.
	bool Play( CBasePlayer@ player, dictionary@ data, Character@ character )
	{
		float nextVoice;

		if( data.get( this.m_Type, nextVoice ) && g_Engine.time < nextVoice )
			return false;

		if( this.m_Voices.length() <= 0 )
			return false;

		this.m_LastUsed = this.m_Voices[ Math.RandomLong( 0, this.m_Voices.length() - 1 ) ];

		g_SoundSystem.PlaySound( player.edict(), CHAN_VOICE, this.LastUsed, this.Volume, ATTN_NORM, 0, character.VoicePitch, 0, true, player.GetOrigin() );

		data[ this.m_Type ] = g_Engine.time + this.Cooldown;

		return true;
	}

	// Play a random voice from the list. returns false if couldn't play.
	bool Play( CBasePlayer@ player )
	{
		return this.Play( player, player.GetUserData(), g_Characters.Get( player ) );
	}
}

final class ASVoiceProfile
{
	private
		string m_Name;

	private
		dictionary m_Voices;

	ASVoiceProfile( meta_api::json::v2::json@ config )
	{
		this.m_Name = config.Name;

		const uint length = config.Length();

		for( uint ui = 0; ui < length; ui++ )
		{
			meta_api::json::v2::json@ voiceSettings = config[ui];

			array<string>@ sounds;
			meta_api::json::v2::fmt::ToArray( voiceSettings[ "sounds" ], sounds );

			this.m_Voices[ voiceSettings.Name ] = ASVoice(
				voiceSettings.Name,
				voiceSettings.ValueOrDefault( "cooldown", 0.1f, false, false ),
				voiceSettings.ValueOrDefault( "volume", 1.0f, false, false ),
				sounds
			);
		}
	}

	const string& get_Name() const property
	{
		return this.m_Name;
	}

	const ASVoice@ GetVoices( const string&in label ) const
	{
		ASVoice@ voices;

		if( this.m_Voices.get( label, @voices ) && voices !is null )
		{
			return voices;
		}

		return null;
	}
}
