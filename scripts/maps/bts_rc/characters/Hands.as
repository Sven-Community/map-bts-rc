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
	// View model hands bodygroups
	enum Hands
	{
		Unset = -1,
		Blue = 0,
		White,
		Orange,
		WhiteBlackHands,
		Hevsuit,
		Cleansuit,
		Gray,
		BlueBlackHands,
		Green,
		GrayGloves,
		// Just a end of enum for size reference.
		__Size__
	};

	namespace Hands
	{
		const string& ToString( const Hands hands )
		{
			switch( hands )
			{
				case Hands::Blue:
					return "Blue";
				case Hands::White:
					return "White";
				case Hands::Orange:
					return "Orange";
				case Hands::WhiteBlackHands:
					return "WhiteBlackHands";
				case Hands::Hevsuit:
					return "Hevsuit";
				case Hands::Cleansuit:
					return "Cleansuit";
				case Hands::Gray:
					return "Gray";
				case Hands::BlueBlackHands:
					return "BlueBlackHands";
				case Hands::Green:
					return "Green";
				case Hands::GrayGloves:
					return "GrayGloves";
				case Hands::Unset:
				default:
					return String::EMPTY_STRING;
			}
		}
	}
}
