# replace the $USER to not take root into account

#void-installer

sudo su

# update the system
xbps-install -Su

# needed by NetworkManager and many others
xbps-install dbus
ln -s /etc/sv/dbus /var/service

xbps-install polkit


# https://docs.voidlinux.org/config/network/networkmanager.html
xbps-install NetworkManager
# disable other network services
rm /var/service/dhcpd
rm /var/service/wpa_supplicant

ln -s /etc/sv/NetworkManager /var/service
# for networkmanager
usermod -aG network $USER

# check for trim
# https://docs.voidlinux.org/config/ssd.html

xbps-install socklog-void
ln -s /etc/sv/socklog-unix /var/service
ln -s /etc/sv/nanoklogd /var/service

xbps-install apparmor
# set apparmor in the kernel
cp /etc/default/grub /etc/default/grub.bak
grep -q 'apparmor=1' /etc/default/grub || 
	sed -i '/^GRUB_CMDLINE_LINUX_DEFAULT=/ s/"$/ apparmor=1 security=apparmor"/' /etc/default/grub

update-grub

xbps-install ntp
ln -s /etc/sv/ntpd /var/service
ntpd -q -g >/dev/null 2>&1

xbps-install tlp
ln -s /etc/sv/tlp /var/service

# if needed with desktop
#xbps-install tlp-pd
#ln -s /etc/sv/tlp-pd /var/service

# TODO: firewall setup 
# TODO: network file system

# https://docs.voidlinux.org/config/session-management.html#turnstile
xbps-install seatd
usermod -aG _seatd $USER
ln -s /etc/sv/seatd /var/service

xbps-install turnstile
ln -s /etc/sv/acpid /var/service
ln -s /etc/sv/turnstiled /var/service
# re-login

# Graphics drivers
xbps-install mesa-dri # needed by wayland

# AMD ONLY
# for the vulkan drivers check directly when encountering a problem

# NVIDIA ONLY
xbps-install void-repo-nonfree
# To find the family card and stuff go to
# https://docs.voidlinux.org/config/graphical-session/graphics-drivers/nvidia.html#nvidia-nvidia-provided-driver
# install the latest nvidia pkg
xbps-install nvidia nvidia-libs-32bit

# WAYLAND
# for wayland I didn't activate the qt support rn
#xbps-install qt5-wayland qt6-wayland

# and for sdl this env var is needed
# SDL_VIDEODRIVER=wayland
xbps-install xorg-server-xwayland
# set this var too for some apps XDG_SESSION_TYPE=wayland

# FONTS
# baseline / bare minimum
xbps-install noto-fonts-ttf noto-fonts-cjk noto-fonts-emoji nerd-fonts
# check it if needed
# https://docs.voidlinux.org/config/graphical-session/fonts.html

# XDG DESKTOP PORTALS
xbps-install xdg-desktop-portal xdg-desktop-portal-gtk xdg-desktop-portal-wlr

# COMPOSITOR
## REDO WITH UMBRIEL
# xbps-install xorg-server-xwayland mangowc

# PIPEWIRE SOUND SETUP
usermod -aG audio $USER
usermod -aG video $USER
xbps-install pipewire

## WIREPLUMBER + PULSEAUDIO
mkdir -p /etc/pipewire/pipewire.conf.d
ln -s /usr/share/examples/wireplumber/10-wireplumber.conf /etc/pipewire/pipewire.conf.d/
ln -s /usr/share/examples/pipewire/20-pipewire-pulse.conf /etc/pipewire/pipewire.conf.d/

# TERMINAL
xbps-install foot

xbps-install neovim
