#!/usr/bin/env bash

kubectl get -A vpa -o json | jq -r '
	.items[]
	| .metadata.name as $name
	| .metadata.namespace as $namespace
	| .status.recommendation.containerRecommendations[]
	| "\($namespace) \($name) \(.containerName)" as $identity
        | "    Target: \(.target.cpu) \(((.target.memory | tonumber) / (1024 * 1024)) | ceil)Mi" as $target
        | "    Lower: \(.lowerBound.cpu) \(((.lowerBound.memory | tonumber) / (1024 * 1024)) | ceil)Mi" as $lower
        | "    Upper: \(.upperBound.cpu) \(((.upperBound.memory | tonumber) / (1024 * 1024)) | ceil)Mi" as $upper
	| [$identity, $target, $lower, $upper] | join("\n")
'
