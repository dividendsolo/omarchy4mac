- `Setup › Git` signs in to GitHub. It opens GitHub's new-token page with the
  scopes this desktop needs already filled (`repo`, `workflow`, `write:packages`,
  `read:org`), names the Mac in the token's description, and runs `gh auth login`
  in a Ghostty window, installing the GitHub CLI first when Homebrew has not put
  it here. The row dims and reads "✓ signed in" once `gh auth token` finds a stored token,
  and after the token is pasted, `gh auth setup-git` teaches git to ask `gh` for
  it (omarchy4mac#184).
