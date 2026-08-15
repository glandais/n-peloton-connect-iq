DEVICE ?= fr945
# The Connect IQ SDK manager uses a different configuration location on Linux
# and macOS. Permit SDK_HOME to be supplied explicitly as well.
SDK_HOME ?= $(shell if [ -f "$(HOME)/.Garmin/ConnectIQ/current-sdk.cfg" ]; then cat "$(HOME)/.Garmin/ConnectIQ/current-sdk.cfg"; else cat "$(HOME)/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg"; fi)
DEPLOY = $(HOME)
PRIVATE_KEY = $(HOME)/.id_rsa_garmin.der
