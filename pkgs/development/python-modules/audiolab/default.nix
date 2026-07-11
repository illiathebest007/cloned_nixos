{
  lib,
  buildPythonPackage,
  fetchurl,
  av,
  click,
  humanize,
  jinja2,
  requests,
  smart-open,
  soundfile,
}:

buildPythonPackage {
  pname = "audiolab";
  version = "0.5.1";
  format = "wheel";

  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/4e/4f/e80942de3c6f4338334473fe9d5cf19a07eee967306524fc9708b2336bb2/audiolab-0.5.1-py3-none-any.whl";
    hash = "sha256-ieBUkIOqeEI/n4yhaWNZX3kjtRUR/3fTLutrSOw4hjM=";
  };

  dependencies = [
    av
    click
    humanize
    jinja2
    requests
    smart-open
    soundfile
  ];

  pythonImportsCheck = [ "audiolab" ];

  meta = {
    description = "Python library for audio processing built on top of SoundFile and PyAV";
    homepage = "https://github.com/pengzhendong/audiolab";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ Tenshock ];
  };
}
