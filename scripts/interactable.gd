class_name Interactable
extends Node3D
## Anything the tanod can use with F: cut, mine, search, open, take, repair, scout.
## Walk up to it, and a prompt shows at the bottom of the screen. Some things are instant;
## others need F held down for a few seconds (a bar fills up). Walking away cancels.
## `game` is the main script (main.gd); these only call its small public helpers.

## How close the tanod must stand.
var reach := 2.2

## What the prompt says, like "Cut bamboo". "" means there is nothing to do here right now.
func prompt(_game) -> String:
	return ""

## Why it can't be done right now (shown in red), or "" when it can.
func blocked(_game) -> String:
	return ""

## Seconds to hold F. 0 = instant.
func work_time(_game) -> float:
	return 0.0

## The tool the tanod holds while working: "axe", "pickaxe" or "" (hands).
func tool_name(_game) -> String:
	return ""

## The motion he does while working (KayKit animation name).
func motion() -> String:
	return "general/Interact"

## Called once the work is done.
func finish(_game) -> void:
	pass

## The spot the tanod turns to face.
func focus() -> Vector3:
	return global_position
