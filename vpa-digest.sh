#!/usr/bin/env bash

kubectl get -A vpa -o json | jq -r '
	.items[]
	| .metadata.name as $name
	| .metadata.namespace as $namespace
	| .status.recommendation.containerRecommendations[]
	| "\($namespace) \($name) \(.containerName)" as $identity
	| try "\(((.target.memory | tonumber) / (1024 * 1024)) | ceil)Mi" catch .target.memory as $targetMem
	| try "\(((.lowerBound.memory | tonumber) / (1024 * 1024)) | ceil)Mi" catch .lowerBound.memory as $lowerMem
	| try "\(((.upperBound.memory | tonumber) / (1024 * 1024)) | ceil)Mi" catch .upperBound.memory as $upperMem
	| "    Target: \(.target.cpu) \($targetMem)" as $target
	| "    Lower: \(.lowerBound.cpu) \($lowerMem)" as $lower
	| "    Upper: \(.upperBound.cpu) \($upperMem)" as $upper
	| [$identity, $target, $lower, $upper] | join("\n")
'
