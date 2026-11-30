local iPadSymbols = import 'iPadSymbols.libsonnet';
{
  new(isPortrait=false):: iPadSymbols.new(isPortrait=isPortrait, isSymbolic=true),
}
