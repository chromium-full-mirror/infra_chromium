# Copyright 2025 The Chromium Authors
# Use of this source code is governed by a BSD-style license that can be
# found in the LICENSE file.

"""Internal library for codesearch queries."""

def _url_quote(s):
    # Replace "%" first so subsequent percent-encoded sequences are not
    # double-encoded. Quote query delimiters and Markdown link-breaking
    # characters (such as parens, brackets, and angle brackets).
    s = s.replace("%", "%25")
    s = s.replace("+", "%2B")
    s = s.replace(" ", "%20")
    s = s.replace('"', "%22")
    s = s.replace("\\", "%5C")
    s = s.replace("#", "%23")
    s = s.replace("&", "%26")
    s = s.replace("?", "%3F")
    s = s.replace("(", "%28")
    s = s.replace(")", "%29")
    s = s.replace("[", "%5B")
    s = s.replace("]", "%5D")
    s = s.replace("{", "%7B")
    s = s.replace("}", "%7D")
    s = s.replace("|", "%7C")
    s = s.replace("^", "%5E")
    s = s.replace("<", "%3C")
    s = s.replace(">", "%3E")
    return s

def _codesearch_query(url, *atoms):
    query = " ".join(atoms)
    return "{}/search?q={}".format(url, _url_quote(query))

def _public_query(*atoms):
    return _codesearch_query("https://cs.chromium.org", *atoms)

def _internal_query(*atoms):
    return _codesearch_query("https://source.corp.google.com", *atoms)

def _query_for_project(project, *atoms):
    if project == "chrome" or project.startswith("chrome-"):
        return _internal_query(*atoms)
    return _public_query(*atoms)

def _location_filter_url(project, path_regexp):
    """Returns a CodeSearch URL for a location filter path regexp."""

    # Strip trailing ".+" from directory patterns (e.g. "foo/bar/.+" ->
    # "foo/bar/"), keeping the trailing "/" so direct links target the
    # directory and CodeSearch queries stay scoped to it.
    stripped_regexp = path_regexp
    if len(path_regexp) > 3 and path_regexp.endswith("/.+") and not path_regexp.endswith("\\/.+"):
        stripped_regexp = path_regexp[:-2]

    if project == "chromium":
        direct_path = stripped_regexp.lstrip("/")

        # Omit "." from the allowlist since unescaped "." is a regex wildcard
        # (and excluding "." also prevents ".." traversal).
        if direct_path and all([c.isalnum() or c in "/-_=" for c in direct_path.codepoints()]):
            return "https://cs.chromium.org/chromium/src/" + direct_path

    # Wrap patterns containing "|" in parentheses so CodeSearch does not parse
    # "|" as a top-level query OR operator.
    file_atom = "file:({})".format(stripped_regexp) if "|" in stripped_regexp else "file:" + stripped_regexp
    return _query_for_project(project, file_atom)

codesearch = struct(
    public_query = _public_query,
    internal_query = _internal_query,
    query_for_project = _query_for_project,
    location_filter_url = _location_filter_url,
)
