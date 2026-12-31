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
Author: Mikk
*/

namespace Character
{
	class T
	{
		// Explicit constructor because this language sucks ass and doesn't care of it's child class implementing one.
		T() {}

		protected
			weakref<Logger> m_Logger = Logger::Shared( "Character" );

		protected
			Classification m_Classify = Classification::Unset;

		const Character::Classification& get_ClassifyBase() property
		{
			return this.m_ClassifyBase;
		}

		protected
			Classification m_ClassifyBase = Classification::Unset;

		const Character::Classification& get_Classify() property
		{
			return this.m_Classify;
		}

		protected
			ASVoiceProfile@ m_Voices;

		ASVoiceProfile@ get_Voices() property
		{
			return @this.m_Voices;
		}

		protected
			int m_VoicePitch;

		int get_VoicePitch() property
		{
			return this.m_VoicePitch;
		}

		protected
			Hands m_Hands;

		Hands& get_HandsGroup() property
		{
			return this.m_Hands;
		}

		protected
			string m_Name;

		const string& get_Name() property
		{
			return this.m_Name;
		}

		void SetClass( const Character::Classification&in classify )
		{
			this.m_Classify = classify;
		}

		T( meta_api::json::v2::json@ config )
		{
			this.m_Name = config.Name;
			this.m_Classify = this.m_ClassifyBase = Classification( int( config[ "classify" ] ) );
			this.m_Hands = Hands( int( config[ "hands" ] ) );
			this.m_VoicePitch = config.ValueOrDefault( "pitch", 100, false, false );

			string voiceProfile;
			if( !config.Get( "voice", voiceProfile ) || ( @this.m_Voices = g_Characters.GetVoiceProfile( voiceProfile ) ) is null )
			{
				switch( this.m_Classify )
				{
					case Classification::Operative:
					case Classification::Security:
					{
						@this.m_Voices = g_Characters.GetVoiceProfile( "barney" );
						break;
					}
					case Classification::Maintenance:
					{
						@this.m_Voices = g_Characters.GetVoiceProfile( "construction" );
						break;
					}
					case Classification::HEV:
					{
						@this.m_Voices = g_Characters.GetVoiceProfile( "helmet" );
						break;
					}
					case Classification::Hazard:
					{
						@this.m_Voices = g_Characters.GetVoiceProfile( "cleansuit" );
						break;
					}
					case Classification::Scientist:
					default:
					{
						@this.m_Voices = g_Characters.GetVoiceProfile( "scientist" );
						break;
					}
				}
			}

			string model;
			snprintf( model, "models/player/%1/%1.mdl", this.m_Name, this.m_Name );
			g_Game.PrecacheModel( model );

			string thumbnail;
			snprintf( thumbnail, "models/player/%1/%1.bmp", this.m_Name, this.m_Name );
			g_Game.PrecacheGeneric( thumbnail );

			g_Characters.Templates[ int( this.m_Classify ) ].insertLast( this );

			if( m_Logger.get() !is null && m_Logger.get().debug.active )
			{
				m_Logger.get().debug( "Registering character \"{}\"\n\tclassify={} \"{}\"\n\thands={} \"{}\"\n\tvoice=\"{}\"\n\tpitch={}\n\tindex={}", {
					this.m_Name,
					this.m_Classify,
					Classification::ToString( this.m_Classify ),
					this.m_Hands,
					Hands::ToString( this.m_Hands ),
					( this.m_Voices is null ? String::EMPTY_STRING : this.m_Voices.Name ),
					this.m_VoicePitch,
					( g_Characters.Templates[ int( this.m_Classify ) ].length() - 1 )
				} );
			}
		}
	}
}
