# `grizzly`

```sh
sudo nixos-generate-config --show-hardware-config > hosts/grizzly/hardware-configuration.nix
mkdir -p ~/.config/sops/age
nix-shell -p ssh-to-age --run "ssh-to-age -private-key -i /tmp/grizzly-ssh-key > ~/.config/sops/age/keys.txt"
sudo nixos-rebuild switch --flake .#grizzly
```

# `kodiak`

```sh
ssh -t kodiak sudo nixos-rebuild switch --flake github:rcastellotti/nics#kodiak
```

### add ssh-key (run on machine with key in secrets/secrets.yaml)

```sh
ssh-keygen -t /tmp/temp # save in KeepassXC
nix-shell -p ssh-to-age --run 'ssh-to-age -private-key -i ~/tmp/temp >> ~/.config/sops/age/keys.txt'
sops --add-age "$(nix shell nixpkgs#ssh-to-age -c ssh-to-age < /tmp/temp.pub)" --rotate --in-place secrets/secrets.yaml
```
