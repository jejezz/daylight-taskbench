/// 경로 비교용: Windows 의 `\`를 `/`로 바꾼다. 테스트의 기대값은 `/`로 적는다.
String slashed(String path) => path.replaceAll('\\', '/');
