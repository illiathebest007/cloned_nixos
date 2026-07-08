{
  lib,
  buildPythonPackage,
  fetchPypi,
  fetchpatch,
  h5py,
  numpy,
  dill,
  astropy,
  scipy,
  pandas,
  pytestCheckHook,
  pytest-cov-stub,
  setuptools,
}:

buildPythonPackage rec {
  pname = "hickle";
  version = "5.0.3";
  pyproject = true;

  src = fetchPypi {
    inherit pname version;
    hash = "sha256-An5RzK0nnRaBI6JEUl5shLrA22RgWzEbC9NJiRvgxT4=";
  };

  patches = [
    # fixes support for numpy 2.x, the PR is not yet merged https://github.com/telegraphic/hickle/pull/186
    # FIXME: Remove this patch when the numpy 2.x support arrives
    ./numpy-2.x-support.patch
    # fixes test failing with numpy 2.3 as ndarray.tostring was deleted
    # FIXME: delete once https://github.com/telegraphic/hickle/pull/187 is merged
    ./numpy-2.3-ndarray-tostring.patch
  ];

  postPatch = ''
    substituteInPlace hickle/legacy_v3/hickle.py \
      --replace-fail "from pkg_resources import get_distribution, DistributionNotFound" ""

    substituteInPlace hickle/loaders/load_builtins.py \
      --replace-fail "string_data = np.asarray(string_data)" "string_data = np.asarray(string_data).view('S1')" \
      --replace-fail "string_data.dtype = 'S1'" ""

    substituteInPlace hickle/loaders/load_numpy.py \
      --replace-fail "string_data = np.array(string_data,copy = False)" "string_data = np.asarray(string_data).view('S1')" \
      --replace-fail "string_data.dtype = 'S1'" ""

    substituteInPlace hickle/lookup.py \
      --replace-fail "type_entry = np.array(type_entry,copy = False)" "type_entry = np.asarray(type_entry).view('S1')" \
      --replace-fail "type_entry.dtype = 'S1'" ""

    substituteInPlace hickle/tests/test_02_hickle_lookup.py \
      --replace-fail "int_np_entry = np.asarray(int_pickle_string)" "int_np_entry = np.asarray(int_pickle_string).view('S1')" \
      --replace-fail "int_np_entry.dtype = 'S1'" "" \
      --replace-fail "list_np_entry = np.array(list_pickle_string,copy = False)" "list_np_entry = np.asarray(list_pickle_string).view('S1')" \
      --replace-fail "list_np_entry.dtype = 'S1'" "" \
      --replace-fail "missing_np_entry = np.array(missing_pickle_string,copy = False)" "missing_np_entry = np.asarray(missing_pickle_string).view('S1')" \
      --replace-fail "missing_np_entry.dtype = 'S1'" "" \
      --replace-fail "item_data = np.asarray(memoryview(b'hallo welt lore grueszet dich ipsum aus der lore von ipsum gelort in ipsum'))" "item_data = np.asarray(memoryview(b'hallo welt lore grueszet dich ipsum aus der lore von ipsum gelort in ipsum')).view('S1')" \
      --replace-fail "item_data.dtype = 'S1'" ""
  '';

  build-system = [ setuptools ];

  dependencies = [
    dill
    h5py
    numpy
  ];

  nativeCheckInputs = [
    astropy
    pandas
    pytestCheckHook
    pytest-cov-stub
    scipy
  ];

  pythonImportsCheck = [ "hickle" ];

  meta = {
    description = "Serialize Python data to HDF5";
    homepage = "https://github.com/telegraphic/hickle";
    changelog = "https://github.com/telegraphic/hickle/releases/tag/v${version}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ bcdarwin ];
  };
}
