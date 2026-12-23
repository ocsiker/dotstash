#!/usr/bin/env bash

# Cache thumbnail
rm -rf ~/.cache/thumbnails/*

# Cache user
du -sh ~/.cache
rm -rf ~/.cache/*

# Cache Trash
rm -rf ~/.local/share/Trash/files/*
rm -rf ~/.local/share/Trash/info/*
