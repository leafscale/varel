/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: src/testing/types.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Testing framework type definitions

******************************************************************************/

module testing

// TestResponse wraps HTTP response with assertion helpers
pub struct TestResponse {
pub:
	status  int
	headers map[string]string
	body    string
	cookies map[string]string
}
