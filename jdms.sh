#!/bin/sh

# Just Deploy My Stuff (JDMS)
# !!! more than heavily inspired !!! by Luke Smith <luke@lukesmith.xyz>
# License: GNU GPLv3

### OPTIONS AND VARIABLES ###

dotfilesrepo="git@github.com:qmkadz/voidrice.git"
progsfile="https://raw.githubusercontent.com/qmkadz/JDMS/refs/heads/master/progs.csv"
repobranch="master"
export TERM=ansi

### FUNCTIONS ###

installpkg() {
	xbps-install -Sy "$1" > /dev/null 2>&1
}

error() {
	# Log to stderr and exit with failure.
	printf "%s\n" "$1" >&2
	exit 1
}

welcomemsg() {
	whiptail --title "Welcome" \
		--msgbox "This script will automatically install a non functional partially-featured Linux base ?\\n\\n-anon" 10 60

	whiptail --title "Important Note!" --yes-button "All ready!" \
		--no-button "Return..." \
		--yesno "Be sure the computer you are using has current xbps updates and refreshed keyrings.\\n\\nIf it does not, the installation of some programs might fail." 8 70
}

getuserandpass() {
	# Prompts user for new username and password.
	name=$(whiptail --inputbox "First, please enter a name for the user account." 10 60 3>&1 1>&2 2>&3 3>&1) || exit 1
	while ! echo "$name" | grep -q "^[a-z_][a-z0-9_-]*$"; do
		name=$(whiptail --nocancel --inputbox "Username not valid. Give a username beginning with a letter, with only lowercase letters, - or _." 10 60 3>&1 1>&2 2>&3 3>&1)
	done
	pass1=$(whiptail --nocancel --passwordbox "Enter a password for that user." 10 60 3>&1 1>&2 2>&3 3>&1)
	pass2=$(whiptail --nocancel --passwordbox "Retype password." 10 60 3>&1 1>&2 2>&3 3>&1)
	while ! [ "$pass1" = "$pass2" ]; do
		unset pass2
		pass1=$(whiptail --nocancel --passwordbox "Passwords do not match.\\n\\nEnter password again." 10 60 3>&1 1>&2 2>&3 3>&1)
		pass2=$(whiptail --nocancel --passwordbox "Retype password." 10 60 3>&1 1>&2 2>&3 3>&1)
	done
}

usercheck() {
	! { id -u "$name" >/dev/null 2>&1; } ||
		whiptail --title "WARNING" --yes-button "CONTINUE" \
			--no-button "No wait..." \
			--yesno "The user \`$name\` already exists on this system. JDMS can install for a user already existing, but it will OVERWRITE any conflicting settings/dotfiles on the user account.\\n\\nJDMS will NOT overwrite your user files, documents, videos, etc., so don't worry about that, but only click <CONTINUE> if you don't mind your settings being overwritten.\\n\\nNote also that JDMS will change $name's password to the one you just gave." 14 70
}

preinstallmsg() {
	whiptail --title "Let's go ?" --yes-button "Ye" \
		--no-button "Nah" \
		--yesno "The rest of the installation will now be totally automated\\n\\nNow press <Ye> to begin the installation" 13 60 || {
		clear
		exit 1
	}
}

adduserandpass() {
	# Adds user `$name` with password $pass1.
	whiptail --infobox "Adding user \"$name\"..." 7 50
	useradd -m -g wheel -s /bin/zsh "$name" > /dev/null 2>&1 ||
		usermod -a -G wheel "$name" && mkdir -p /home/"$name" && chown "$name":wheel /home/"$name" && chmod 700 /home/"$name"
	export repodir="/home/$name/.local/src"
	mkdir -p "$repodir"
	chown -R "$name":wheel "$(dirname "$repodir")"
	echo "$name:$pass1" | chpasswd
	unset pass1 pass2
}

localinstall() {
	echo "install $1 from a local repo based on a template" >> report
}

maininstall() {
	# Installs all needed programs from main repo.
	whiptail --title "JDMS Installation" --infobox "Installing \`$1\` ($n of $total).\\n\\n$2" 9 70
	installpkg "$1"
}

installationloop() {
	([ -f "$progsfile" ] && cp "$progsfile" /tmp/progs.csv) ||
		curl -Ls "$progsfile" | sed '/^#/d' > /tmp/progs.csv
	total=$(wc -l </tmp/progs.csv)
	while IFS=, read -r tag program comment; do
		n=$((n + 1))
		echo "$comment" | grep -q "^\".*\"$" &&
			comment="$(echo "$comment" | sed -E "s/(^\"|\"$)//g")"
		case "$tag" in
		# "A") aurinstall "$program" "$comment" ;;
		# "G") gitmakeinstall "$program" "$comment" ;;
		# "P") pipinstall "$program" "$comment" ;;
		"L") localinstall "$program" "$comment" ;;
		*) maininstall "$program" "$comment" ;;
		esac
	done </tmp/progs.csv
}

putgitrepo() {
	# Downloads a gitrepo $1 and places the files in $2 only overwriting conflicts
	whiptail --infobox "Downloading and installing config files..." 7 60
	[ -z "$3" ] && branch="master" || branch="$repobranch"
	dir=$(mktemp -d)
	[ ! -d "$2" ] && mkdir -p "$2"
	chown "$name":wheel "$dir" "$2"
	sudo -u "$name" git -C "$repodir" clone --depth 1 \
		--single-branch --no-tags -q --recursive -b "$branch" \
		--recurse-submodules "$1" "$dir"
	sudo -u "$name" cp -rfT "$dir" "$2"
}

finalize() {
	whiptail --title "All done" \
		--msgbox "Provided there were no hidden errors, the script completed successfully and all the programs and configuration files should be in place.\\n\\n- anon" 13 80
}

### THE ACTUAL SCRIPT ###

# Check if user is root. Install whiptail.
xbps-install -Suy newt ||
    error "Are you sure you're running this as the root user, are on void and have an internet connection?"

# Get and verify username and password.
getuserandpass || error "User exited."

# Give warning if user already exists.
usercheck || error "User exited."

# Last chance for user to back out before install.
preinstallmsg || error "User exited."

### The rest of the script requires no user input.

for x in curl ca-certificates base-devel git ntp zsh dash socklog-void; do
	whiptail --title "JDMS Installation" \
		--infobox "Installing \`$x\` which is required to install and configure other programs." 8 70
	installpkg "$x"
done

# enable socklog
ln -s /etc/sv/socklog-unix /var/service
ln -s /etc/sv/nanoklogd /var/service

whiptail --title "JDMS Installation" \
	--infobox "Synchronizing system time to ensure successful and secure installation of software..." 8 70
ln -s /etc/sv/isc-ntpd /var/service

adduserandpass || error "Error adding username and/or password."

# Allow user to run sudo without password. Since AUR programs must be installed
# in a fakeroot environment, this is required for all builds with AUR.
trap 'rm -f /etc/sudoers.d/jdms-temp' HUP INT QUIT TERM PWR EXIT
echo "%wheel ALL=(ALL) NOPASSWD: ALL
Defaults:%wheel,root runcwd=*" > /etc/sudoers.d/jdms-temp

# The command that does all the installing. Reads the progs.csv file and
# installs each needed program the way required. Be sure to run this only after
# the user has been created and has privileges to run sudo without a password
# and all build dependencies are installed.
installationloop

# Install the dotfiles in the user's home directory, but remove .git dir and
# other unnecessary files.
putgitrepo "$dotfilesrepo" "/home/$name" "$repobranch"
rm -rf "/home/$name/README.md" "/home/$name/LICENSE" "/home/$name/FUNDING.yml"

# Make zsh the default shell for the user.
chsh -s /bin/zsh "$name" >/dev/null 2>&1
sudo -u "$name" mkdir -p "/home/$name/.cache/zsh/"
sudo -u "$name" mkdir -p "/home/$name/.local/share/abook/"
sudo -u "$name" mkdir -p "/home/$name/.config/mpd/playlists/"

# Make dash the default #!/bin/sh symlink.
ln -sfT /bin/dash /bin/sh >/dev/null 2>&1

# Allow wheel users to sudo with password and allow several system commands
# (like `shutdown` to run without password).
echo "%wheel ALL=(ALL:ALL) ALL" >/etc/sudoers.d/00-jdms-wheel-can-sudo
echo "%wheel ALL=(ALL:ALL) NOPASSWD: /usr/bin/shutdown,/usr/bin/reboot,/usr/bin/poweroff suspend,/usr/bin/nmtui,/usr/bin/mount,/usr/bin/umount,/usr/bin/xbps-install -Syu" >/etc/sudoers.d/01-jdms-cmds-without-password
echo "Defaults editor=/usr/bin/nvim" >/etc/sudoers.d/02-jdms-visudo-editor
# mkdir -p /etc/sysctl.d
# echo "kernel.dmesg_restrict = 0" > /etc/sysctl.d/dmesg.conf

# Security
whiptail --title "JDMS Installation" \
	--infobox "Pushing security parameters so you don't feel naked" 8 70
## Kernel parameters
### Set apparmor in the kernel
cp /etc/default/grub /etc/default/grub.bak
grep -q 'apparmor=1' /etc/default/grub || 
	sed -i '/^GRUB_CMDLINE_LINUX_DEFAULT=/ s/"$/ apparmor=1 security=apparmor"/' /etc/default/grub

### Protect yourself against DMA
### https://en.wikipedia.org/wiki/DMA_attack
### https://mjg59.dreamwidth.org/54433.html
grep -q 'intel_iommu=on amd_iommu=on efi=disable_early_pci_dma' /etc/default/grub || 
	sed -i '/^GRUB_CMDLINE_LINUX_DEFAULT=/ s/"$/ intel_iommu=on amd_iommu=on efi=disable_early_pci_dma"/' /etc/default/grub

update-grub

# This file should be kept empty so that nobody can do so login as root from a terminal
# truncate -s 0 /etc/securetty
grep -Fq "$(printf 'auth\t\trequired\tpam_wheel.so\tuse_uid')" /etc/pam.d/su ||
	echo -e "auth\t\trequired\tpam_wheel.so\tuse_uid" >> /etc/pam.d/su

grep -Fq "$(printf 'auth\t\trequired\tpam_wheel.so\tuse_uid')" /etc/pam.d/su-l ||
	echo -e "auth\t\trequired\tpam_wheel.so\tuse_uid" >> /etc/pam.d/su-l

# Lock the root account
passwd -l root

# Deny ssh login as root
if [ -e /etc/ssh/sshd_config ]; then
    echo "PermitRootLogin no" >> /etc/ssh/sshd_config
fi

# Change the machine id to the whonix common machine-id
echo "b08dfa6083e7567a1921a715000001fb" > /var/lib/dbus/machine-id

# reduce the information for the attacker
chmod 700 /boot /usr/src /lib/modules /usr/lib/modules

# Kernel modules modifications
mkdir -p /etc/sysctl.d/

## Disable core dumps to avoid leaking
## sensitive information, such as passwords and encryption keys
echo "kernel.core_pattern=|/bin/false" > /etc/sysctl.d/00-disable-core-dumps.conf

## Swap at last
echo "vm.swappiness=1" > /etc/sysctl.d/10-swap-at-last.conf

## randomize ipv6
echo -e "net.ipv6.conf.all.use_tempaddr=2\nnet.ipv6.conf.default.use_tempaddr=2" > /etc/sysctl.d/20-random-ipv6.conf

# Cleanup
rm -f /etc/sudoers.d/jdms-temp

# Last message! Install complete!
date >> report
finalize