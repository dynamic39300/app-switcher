"use strict";

// Pin this comparison page without changing the shared prototype's defaults.
{
  const url = new URL(location.href);
  url.searchParams.set("material", "tide");
  if (!url.searchParams.has("tone")) url.searchParams.set("tone", "dark");
  history.replaceState(null, "", url);
}
