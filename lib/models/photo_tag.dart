/// 서버가 사진에 붙이는 태그. 서버(PhotoPreProcessor/src/get_tag.py)와 같아야 한다.
const photoTags = {
  "동물": ["개", "고양이", "다람쥐", "햄스터", "새", "곤충", "파충류", "해양생물", "물고기", "돼지"],
  "풍경": ["산", "바다", "강", "들판", "숲", "하늘"],
};

/// 맞는 태그가 없는 사진에 서버가 붙이는 태그
const otherTag = "other";

/// 화면에 보여줄 태그 이름
String tagLabel(String tag) => tag == otherTag ? "기타" : tag;
