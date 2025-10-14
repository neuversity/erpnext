#!/usr/bin/env bash

WORKING_DIR=$(pwd)
SCRIPT_DIR=$(dirname "$(readlink -f "$0")")
echo "Working directory: $WORKING_DIR"

if [ ! -f "$WORKING_DIR/.env" ]; then
	echo ".env not found in $WORKING_DIR"
	exit 1
fi

source "$WORKING_DIR/.env"
source "$SCRIPT_DIR/lib.env"

export DRY_RUN

if [ -z "$APP_NAME" ]; then
	echo "APP_NAME is not set in .env"
	exit 1
fi

RESTART=false
MIGRATE=false
BUILD=false
DRY_RUN=false

while [[ $# -gt 0 ]]; do
	case $1 in
	--restart)
		RESTART=true
		;;
	--migrate)
		MIGRATE=true
		;;
	--build)
		BUILD=true
		;;
	--dry-run)
		DRY_RUN=true
		;;
	*)
		echo "Unknown option: $1"
		;;
	esac
	shift
done

if [ -z "$TARGET_SERVER" ]; then
	echo "TARGET_SERVER is not set."
	# ask for target server using stdin
	read -p "Enter target server: " TARGET_SERVER
	echo "Using target server: $TARGET_SERVER"
	if [ -z "$TARGET_SERVER" ]; then
		echo "No target server provided. Exiting."
		exit 1
	fi
fi

dst_dir="/home/frappe/frappe-bench/apps/$APP_NAME"
echo "Preparing to deploy $APP_NAME to $TARGET_SERVER"
echo "From \"$PWD\" to frappe@${TARGET_SERVER}:${dst_dir}"

read -p "This will deploy $APP_NAME to $TARGET_SERVER, continue? [y/N]" -n 1 -r
if [[ $REPLY =~ ^[Yy]$ ]]; then
	sync_to_server . $dst_dir
fi

if [ "$MIGRATE" = true ]; then
	echo "Migrating database on $TARGET_SERVER..."
	migrate_database
fi

if [ "$BUILD" = true ]; then
	echo "Building assets on $TARGET_SERVER..."
	build_assets
fi

if [ "$RESTART" = true ]; then
	echo "Restarting services on $TARGET_SERVER..."
	restart_server
fi
