# Mail

## Daemonize

After maildirs have been provisioned

```bash
~/.local/libexec/isync/daemonize.sh
```

## Oauth2

[Reference](https://github.com/neomutt/neomutt/tree/main/contrib/oauth2)

### Conf

```
AuthMechs XOAUTH2
PassCmd "mutt-oauth2 -- ~/.local/state/isync/<email>.oauth.asc"
```

### New token

```bash
mutt-oauth2 --verbose --provider microsoft \
  --authorize \
  --client-id '<client_id>' \
  --email '<email>' \
  --authflow localhostauthcode \
  -- "$HOME/.local/state/isync/<email>.oauth.asc"
```

### Verify token

```bash
mutt-oauth2 --verbose --provider microsoft \
  --test \
  -- "$HOME/.local/state/isync/<email>.oauth.asc"
```
